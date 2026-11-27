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

## References

- Huawei Cloud Terraform provider documentation: <https://registry.terraform.io/providers/huaweicloud/huaweicloud/latest/docs>
- Huawei Cloud Terraform boilerplate: <https://github.com/huaweicloud-latam/terraform-boilerplate>
- ModelArts Dedicated Resource Pools: <https://support.huaweicloud.com/intl/en-us/resmgmt-modelarts/resmgmt-modelarts_0003.html>
