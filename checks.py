"""Assertions run against the mocked AWS account after `terraform apply` (see local-test.sh)."""
import json
import os

import boto3

EP = os.environ.get("AWS_ENDPOINT_URL")  # unset = real AWS
OUT = {k: v["value"] for k, v in json.load(open(os.environ["TF_OUTPUTS"])).items()}
ec2 = boto3.client("ec2", endpoint_url=EP)
s3 = boto3.client("s3", endpoint_url=EP)
iam = boto3.client("iam", endpoint_url=EP)
PASSED = []


def check(name, cond, detail=""):
    if not cond:
        raise SystemExit(f"FAIL: {name} {detail}")
    PASSED.append(name)
    print(f"PASS: {name}" + (f" ({detail})" if detail else ""))

vpc = ec2.describe_vpcs(VpcIds=[OUT["vpc_id"]])["Vpcs"][0]
check("VPC CIDR is 10.0.0.0/16", vpc["CidrBlock"] == "10.0.0.0/16")
sub = ec2.describe_subnets(SubnetIds=[OUT["public_subnet_id"]])["Subnets"][0]
check("public subnet 10.0.0.0/24 in VPC", sub["CidrBlock"] == "10.0.0.0/24" and sub["VpcId"] == OUT["vpc_id"])
check("public subnet auto-assigns public IPs", sub["MapPublicIpOnLaunch"])
igw = ec2.describe_internet_gateways(InternetGatewayIds=[OUT["igw_id"]])["InternetGateways"][0]
check("IGW attached to VPC", igw["Attachments"][0]["VpcId"] == OUT["vpc_id"])

rts = ec2.describe_route_tables(Filters=[{"Name": "association.subnet-id", "Values": [OUT["public_subnet_id"]]}])["RouteTables"]
check("public subnet has its own route table", len(rts) == 1)
check("default route 0.0.0.0/0 -> IGW", any(r.get("DestinationCidrBlock") == "0.0.0.0/0" and r.get("GatewayId") == OUT["igw_id"] for r in rts[0]["Routes"]))
sg = ec2.describe_security_groups(GroupIds=[OUT["web_sg_id"]])["SecurityGroups"][0]
check("SG allows HTTP 80 from anywhere", any(p.get("FromPort") == 80 and any(r["CidrIp"] == "0.0.0.0/0" for r in p["IpRanges"]) for p in sg["IpPermissions"]))
acl = ec2.describe_network_acls(Filters=[{"Name": "association.subnet-id", "Values": [OUT["public_subnet_id"]]}])["NetworkAcls"][0]
check("custom NACL associated with public subnet", not acl["IsDefault"])

print(f"ALL {len(PASSED)} CHECKS PASSED")
