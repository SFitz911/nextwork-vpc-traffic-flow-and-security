# ---- Part 1 foundation: VPC + public subnet + internet gateway ----
resource "aws_vpc" "nextwork" {
  cidr_block           = "10.0.0.0/16"   # 65,536 private IPs for everything we build
  enable_dns_hostnames = true
  tags                 = { Name = "NextWork VPC" }
}

data "aws_availability_zones" "available" {}

resource "aws_subnet" "public" {
  vpc_id                  = aws_vpc.nextwork.id
  cidr_block              = "10.0.0.0/24"  # 256 IPs
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true            # what makes it "public" in practice (plus the IGW route)
  tags                    = { Name = "NextWork Public Subnet" }
}

resource "aws_internet_gateway" "igw" {
  vpc_id = aws_vpc.nextwork.id
  tags   = { Name = "NextWork IG" }
}

# ---- Part 2: route table, security group, network ACL ----
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.nextwork.id
  route {
    cidr_block = "0.0.0.0/0"               # all internet-bound traffic...
    gateway_id = aws_internet_gateway.igw.id # ...goes out through the IGW
  }
  tags = { Name = "NextWork Public Route Table" }
}

resource "aws_route_table_association" "public" {
  subnet_id      = aws_subnet.public.id
  route_table_id = aws_route_table.public.id
}

resource "aws_security_group" "web" {
  name        = "NextWork Security Group"
  description = "A Security Group for the NextWork VPC."
  vpc_id      = aws_vpc.nextwork.id
  ingress {
    description = "HTTP from anywhere"
    from_port   = 80
    to_port     = 80
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_network_acl" "public" {
  vpc_id     = aws_vpc.nextwork.id
  subnet_ids = [aws_subnet.public.id]
  ingress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  egress {
    rule_no    = 100
    protocol   = "-1"
    action     = "allow"
    cidr_block = "0.0.0.0/0"
    from_port  = 0
    to_port    = 0
  }
  tags = { Name = "NextWork Network ACL" }
}

output "vpc_id" { value = aws_vpc.nextwork.id }
output "public_subnet_id" { value = aws_subnet.public.id }
output "igw_id" { value = aws_internet_gateway.igw.id }
output "web_sg_id" { value = aws_security_group.web.id }
