resource "aws_vpc" "tools" {
  cidr_block           = var.tools_vpc_cidr
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name = var.tools_vpc_name
  }
}

resource "aws_subnet" "tools_public" {
  vpc_id            = aws_vpc.tools.id
  cidr_block        = var.tools_public_subnet_cidr
  availability_zone = var.tools_availability_zone

  tags = {
    Name = "${var.tools_vpc_name}-public"
  }
}

resource "aws_subnet" "tools_private" {
  vpc_id            = aws_vpc.tools.id
  cidr_block        = var.tools_private_subnet_cidr
  availability_zone = var.tools_availability_zone

  tags = {
    Name = "${var.tools_vpc_name}-private"
  }
}

resource "aws_internet_gateway" "tools" {
  vpc_id = aws_vpc.tools.id

  tags = {
    Name = "${var.tools_vpc_name}-igw"
  }
}

resource "aws_route_table" "tools_public" {
  vpc_id = aws_vpc.tools.id

  route {
    cidr_block      = var.public_route_cidr
    gateway_id      = aws_internet_gateway.tools.id
  }

  tags = {
    Name = "${var.tools_vpc_name}-public-rt"
  }
}

resource "aws_route_table_association" "tools_public" {
  subnet_id      = aws_subnet.tools_public.id
  route_table_id = aws_route_table.tools_public.id
}

resource "aws_route_table" "tools_private" {
  vpc_id = aws_vpc.tools.id

  tags = {
    Name = "${var.tools_vpc_name}-private-rt"
  }
}

resource "aws_route_table_association" "tools_private" {
  subnet_id      = aws_subnet.tools_private.id
  route_table_id = aws_route_table.tools_private.id
}
