# Create a VPC. ta_dev==terraform-ansible
resource "aws_vpc" "ta_dev_vpc" {
  cidr_block           = "10.10.0.0/16"
  enable_dns_hostnames = true

  tags = {
    Name = "ta-dev"
  }
}

# create public subnets and private subnets.
# variable to hold availability zones 
variable "aws-azs" {
  type    = list(string)
  default = ["us-east-1a", "us-east-1b"]

}

# variable to hold public subnet cidr blocks
variable "ta_dev_public_subnet" {
  type        = list(string)
  description = "Public Subnet CIDR values"
  default     = ["10.10.1.0/24", "10.10.2.0/24"]
}

# variable to hold private subnet cidr blocks
variable "ta_dev_prvate_subnet" {
  type        = list(string)
  description = "Private Subnet CIDR values"
  default     = ["10.10.3.0/24", "10.10.4.0/24"]
}

# create public subnets
resource "aws_subnet" "ta_dev_public_subnet" {
  count                   = length(var.aws-azs)
  vpc_id                  = aws_vpc.ta_dev_vpc.id
  cidr_block              = var.ta_dev_public_subnet[count.index]
  availability_zone       = var.aws-azs[count.index]
  map_public_ip_on_launch = true

  tags = {
    Name = "ta-dev-public-subnet-${count.index + 1}"
  }
}

# create private subnets
resource "aws_subnet" "ta_dev_private_subnet" {
  count             = length(var.aws-azs)
  vpc_id            = aws_vpc.ta_dev_vpc.id
  cidr_block        = var.ta_dev_prvate_subnet[count.index]
  availability_zone = var.aws-azs[count.index]
  tags = {
    Name = "ta-dev-private-subnet-${count.index + 1}"
  }
}

# Create internet gateway for pub-subnets to access public internet
resource "aws_internet_gateway" "ta_dev_igw" {
  vpc_id = aws_vpc.ta_dev_vpc.id

  tags = {
    Name = "ta-dev-igw"
  }
}

# Create route-table to route traffic from pub-subnet to igw
resource "aws_route_table" "ta_dev_public_rt" {
  vpc_id = aws_vpc.ta_dev_vpc.id

  tags = {
    Name = "ta-dev-public-rt"
  }
}
# Create route to allow all traffic from pub-subnet to igw
resource "aws_route" "ta_dev_public_rt_route" {
  route_table_id         = aws_route_table.ta_dev_public_rt.id
  destination_cidr_block = "0.0.0.0/0"
  gateway_id             = aws_internet_gateway.ta_dev_igw.id
}

# Associate route-table with public subnets
resource "aws_route_table_association" "ta_dev_public_rt_assoc" {
  count          = length(aws_subnet.ta_dev_public_subnet)
  subnet_id      = aws_subnet.ta_dev_public_subnet[count.index].id
  route_table_id = aws_route_table.ta_dev_public_rt.id
}
# Create security group for public subnets
resource "aws_security_group" "ta_dev_public_sg" {
  name        = "ta_dev_public_sg"
  description = "Allow SSH and HTTP inbound traffic"
  vpc_id      = aws_vpc.ta_dev_vpc.id
  tags = {
    Name = "ta-dev-public-sg"
  }
}
# Create vpc security group ingress rules
resource "aws_vpc_security_group_ingress_rule" "ta_dev_public_sg_ingress1" {
  security_group_id = aws_security_group.ta_dev_public_sg.id
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}
resource "aws_vpc_security_group_ingress_rule" "ta_dev_public_sg_ingress2" {
  security_group_id = aws_security_group.ta_dev_public_sg.id
  from_port         = 22
  to_port           = 22
  ip_protocol       = "tcp"
  cidr_ipv4         = "0.0.0.0/0"
}
# Create vpc security group egress rules
resource "aws_vpc_security_group_egress_rule" "ta_dev_public_sg_egress" {
  security_group_id = aws_security_group.ta_dev_public_sg.id
  #   from_port        = 0
  #   to_port          = 0    
  ip_protocol = "-1"
  cidr_ipv4   = "0.0.0.0/0"
}
# Create  EC2 key pair to control login access to EC2 instances
resource "aws_key_pair" "ta_dev_ec2_auth" {
  key_name   = "ta-dev-ec2-auth"
  public_key = file("~/.ssh/awsdevkey.pub")
}

# Create ec2 instance in the public subnet
resource "aws_instance" "ta_dev_ec2_instance-1" {
  ami                         = data.aws_ami.ta_dev_server_ami.id
  instance_type               = "t2.micro"
  subnet_id                   = aws_subnet.ta_dev_public_subnet[0].id
  vpc_security_group_ids      = [aws_security_group.ta_dev_public_sg.id]
  key_name                    = aws_key_pair.ta_dev_ec2_auth.key_name
  associate_public_ip_address = true
  iam_instance_profile = aws_iam_instance_profile.ta_dev_ec2_instance_profile.name
  tags = {
    Name = "ta-dev-ec2-instance"
  }
}

# Create S3 bucket using variable for bucket name
resource "aws_s3_bucket" "ta_dev_s3_bucket" {
  bucket        = var.ta_dev_s3_bucket_name
  force_destroy = true

  tags = {
    Name        = "ta-dev-s3-bucket"
    Environment = "Dev"
  }
}

# make the bucket private
resource "aws_s3_bucket_public_access_block" "ta_dev_s3_bucket_public_access" {
  bucket                  = aws_s3_bucket.ta_dev_s3_bucket.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Define an IAM Policy for S3 Acess 
resource "aws_iam_policy" "s3_access_policy" {
  name        = "ta-dev-s3-access-policy"
  description = "IAM policy to allow EC2 to access S3 bucket"
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = [
          "s3:ListBucket",
          "s3:GetObject",
          "s3:PutObject",
          # "s3:DeleteObject"
        ]
        Effect = "Allow"
        Resource = [
          aws_s3_bucket.ta_dev_s3_bucket.arn,
          "${aws_s3_bucket.ta_dev_s3_bucket.arn}/*"
        ]
      }
    ]
  })
}

# Create an IAM Role for EC2 to assume
resource "aws_iam_role" "ta_dev_ec2_role" {
  name = "ta-dev-ec2-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })
}

# Attach the policy to the role 
resource "aws_iam_role_policy_attachment" "ta_dev_ec2_role_attach" {
  role       = aws_iam_role.ta_dev_ec2_role.name
  policy_arn = aws_iam_policy.s3_access_policy.arn
}
# Create an instance profile to link the role to EC2 instance
resource "aws_iam_instance_profile" "ta_dev_ec2_instance_profile" {
  name = "ta-dev-ec2-instance-profile"
  role = aws_iam_role.ta_dev_ec2_role.name
}