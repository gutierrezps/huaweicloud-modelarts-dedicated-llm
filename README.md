# Dedicated LLM deployment on Huawei Cloud ModelArts

This repository contains the Terraform code and instructions to deploy a LLM
in'a dedicated resource pool of Huawei Cloud ModelArts, for scenarios when
it's not possible to use MaaS in CN-Hong Kong region (e.g. due to industry
regulations).

## Requirements

- Huawei Cloud account
- AK/SK of an IAM User with permission to create the required VPC, ECS,
  Enterprise VPN, VPC Endpoint, and DNS resources
- Terraform installed

## Deploy infrastructure

First, create the resources using the code inside `tf` folder.

Follow the steps below inside `tf` folder:

1. Make a copy of `terraform.tfvars.example` named `terraform.tfvars` and
   set AK, SK and passwords;
2. Run `terraform init` the first time to download provider files;
3. Run `terraform plan` to check what will be done;
4. Run `terraform apply` to provision the infrastructure.

## Upload container image to SWR

The ascend/vllm-ascend container image will be used to serve the LLM model in
the dedicated resource pool.

Log in to `ecs-model-downloader` and run the following commands to make a copy
of it in a SWR repository of your own account (replace `SWR_ORG_NAME` with the
name of your SWR organization):

```sh
apt install -y docker.io

# Content size is ~6.4GB (download size, compressed)
# Disk usage is ~24GB (uncompressed image)
docker pull --platform linux/arm64 quay.io/ascend/vllm-ascend:DeepSeekV4-flash-0731

docker tag quay.io/ascend/vllm-ascend:DeepSeekV4-flash-0731 \
  swr.sa-brazil-1.myhuaweicloud.com/SWR_ORG_NAME/vllm-ascend:DeepSeekV4-flash-0731

# Run the temporary login command obtained through Terraform
$(terraform output -raw swr_login_command)

docker push swr.sa-brazil-1.myhuaweicloud.com/SWR_ORG_NAME/vllm-ascend:DeepSeekV4-flash-0731
```

## Download model to ECS

Take DeepSeek-V4-Flash as example. Log in to `ecs-model-downloader` and run
the following commands (Ubuntu 24.04 used as reference):

```sh
apt install -y python3.12-venv

mkdir ~/models

cd ~/models

python3 -m venv .venv

source .venv/bin/activate

pip install modelscope

# Download the model to the local dir. It should take around 1-2 hours
# when using an EIP with 1,000 Mbit/s in LA-Sao Paulo1 region
modelscope download \
   --model eric8810/DeepSeek-V4-Flash-0731-w4a8 \
   --local-dir DeepSeek-V4-Flash-0731-w4a8
```

The model files will be downloaded from <https://www.modelscope.cn/models/eric8810/DeepSeek-V4-Flash-0731-w4a8>
to the local dir `~/models/DeepSeek-V4-Flash-0731-w4a8`.

## Upload model to OBS

```sh
cd ~/models

wget https://obs-community-intl.obs.ap-southeast-1.myhuaweicloud.com/obsutil/current/obsutil_linux_amd64.tar.gz

tar -xzvf obsutil_linux_amd64.tar.gz

mv obsutil_linux_amd64_x.x.x/obsutil /usr/local/bin

# Create the obsutil configuration file
obsutil config -interactive
# leave ak and sk empty
# endpoint: obs.sa-brazil-1.myhuaweicloud.com (if using LA-Sao Paulo1 region)
# leave token empty

# -------
# edit the obsutil configuration file to use ECS Agency authentication
# instead of AK/SK
vi ~/.obsutilconfig
# remove the following lines:
# ak=...
# sk=...

# add the following line
# autoChooseSecurityProvider=true
# -------

# Confirm you can list the buckets of your account
obsutil ls -s

# Upload the model files to the OBS bucket. It should take around 25-30 mins.
obsutil cp -r -f DeepSeek-V4-Flash-0731-w4a8 obs://OBS_BUCKET_NAME/
```

## Register vLLM image in ModelArts

In the ModelArts Console, on the left-side menu, click on **Asset Management** >
**Image Management** > **Registered Images** and click on the **Register**
button.

![Register a new image on ModelArts](docs/modelarts-image-register.jpg)

Use the following configuration, and then click on **Register** at the bottom:

- **SWR Source**: tag of your vLLM image,
  e.g. `swr.sa-brazil-1.myhuaweicloud.com/SWR_ORG_NAME/vllm-ascend:DeepSeekV4-flash-0731`
- **Architecture**: ARM
- **Type**: NPU
- **Specifications**: Snt9b

![Image configuration on ModelArts](docs/modelarts-image-register-config.jpg)

## Create the Dedicated Resource Pool

In the ModelArts Console, on the left-side menu, click on **Resource Management** >
**Dedicated Resource Pool** and click on the **Buy Dedicated Resource Pool**
button.

![Buy dedicated resource pool on ModelArts](docs/modelarts-buy-dedicated-pool.jpg)

Use the following configuration:

- **Billing Mode**: Pay-per-use
- **Resource Pool Type**: Physical Resource Pool
- **Used By**: Model Deploy
- **Cluster Scale**: 50 Nodes
- **Number of cluster control plane nodes**: Single node
- **Node Pool Name**: nodepool-vllm
- **Flavor Type**: NPU
- **CPU Architecture**: ARM
- **Flavor**: modelarts.bm.npu.arm.8snt9b2.d
- **Storage Configuration**
  - **System Disk Size**: 1024 GiB
  - **Data Disk Space Allocation / Pod / Disk Space:** 500 GiB
- **Cluster Management / Name**: modelarts-dedicated-pool-01
- Check the box **I have read and agree to ModelArts Resource Pool Monitoring Overview**

Leave the other settings with their default values and click **Buy Now** at the
bottom.

![Dedicated resource pool configuration on ModelArts (1)](docs/modelarts-buy-dedicated-pool-config1.jpg)

![Dedicated resource pool configuration on ModelArts (2)](docs/modelarts-buy-dedicated-pool-config2.jpg)

![Dedicated resource pool configuration on ModelArts (3)](docs/modelarts-buy-dedicated-pool-config3.jpg)

![Dedicated resource pool configuration on ModelArts (4)](docs/modelarts-buy-dedicated-pool-config4.jpg)

![Dedicated resource pool configuration on ModelArts (5)](docs/modelarts-buy-dedicated-pool-config5.jpg)

Wait until the resource pool status is **Running**, which should take around 15
minutes. Then wait another 15 minutes for the Model Deployment to be available.

![Dedicated resource pool running on ModelArts](docs/modelarts-dedicated-pool-running.jpg)

Click on the resource pool name, select the **Plug-ins** tab, search for "log"
and install the **Log Collector** plugin, configuring the log group and log
stream created by Terraform (**lts-group-modelarts** and **lts-stream-modelarts**).

![Resource pool plug-ins list on ModelArts](docs/modelarts-resource-pool-plugins.jpg)

![LTS plug-in configuration on ModelArts](docs/modelarts-resource-pool-lts-plugin-config.jpg)

## Create API Key

In the ModelArts Console, on the left-side menu, click on **Development & Production** >
**Model Deployment** > **Real-Time Services**, select the **API Key Authorization Management**
tab and click on the **Create API Key** button.

![Create API Key on ModelArts](docs/modelarts-create-api-key.jpg)

Give it a name and click on **OK**. A CSV file should be downloaded
automatically, with a content like the following:

```plain
id,api_key,scope,workspace_id,create_time,domain_id,project_id
2c9***681,ouG***0zv_0r6***G3L_rN1***QBA,USER,0,2026-11-28T04:49:29.897635,28e***8d3,677***1c5
```

In the example above, the API key is `ouG***0zv_0r6***G3L_rN1***QBA`.

## Deploy the LLM

In the ModelArts Console, on the left-side menu, click on **Development & Production** >
**Model Deployment** > **Real-Time Services**, select the **Real-Time Inference**
tab and click on the **Deploy** button.

![Deploy real-time inference service on ModelArts](docs/modelarts-deploy-real-time-inference.jpg)

Use the following configuration:

- **Service Name**: service-DeepSeek-V4-Flash-0731
- **Service Type**: Other
- **Service Protocol**: HTTPS
- **Authentication Mode**: API KEY
- **More Settings / Internet Access**: disabled
- **High Availability Settings / Request Timeout**: 120 s
- **Advanced / Ingest Logs to LTS**: enabled
- **Advanced / Ingest Logs to LTS / Kubernetes events**: enabled

![Service configuration on ModelArts (1)](docs/modelarts-service-config1.jpg)

![Service configuration on ModelArts (2)](docs/modelarts-service-config2.jpg)

Click **Next** to configure the deployment, and use the following configuration:

- **Deployment Name**: deploy-DeepSeek-V4-Flash-0731
- **Resource Settings**: select the dedicated resource pool created previously

...

## References

- Huawei Cloud Terraform provider documentation: <https://registry.terraform.io/providers/huaweicloud/huaweicloud/latest/docs>
- Huawei Cloud Terraform boilerplate: <https://github.com/huaweicloud-latam/terraform-boilerplate>
- ModelArts Dedicated Resource Pools: <https://support.huaweicloud.com/intl/en-us/resmgmt-modelarts/resmgmt-modelarts_0003.html>
