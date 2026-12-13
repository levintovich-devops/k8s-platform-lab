output "vpc_name" {
  description = "Name tag of the permanent VPC."
  value       = var.vpc_name
}

output "vpc_id" {
  description = "ID of the permanent VPC."
  value       = aws_vpc.lab.id
}

output "vpc_cidr" {
  description = "IPv4 CIDR block of the permanent VPC."
  value       = aws_vpc.lab.cidr_block
}

output "internet_gateway_id" {
  description = "ID of the VPC Internet Gateway."
  value       = aws_internet_gateway.lab.id
}

output "public_subnet_a_id" {
  description = "ID of the public subnet in the first Availability Zone."
  value       = aws_subnet.public_a.id
}

output "public_subnet_a_cidr" {
  description = "IPv4 CIDR block of the first public subnet."
  value       = aws_subnet.public_a.cidr_block
}

output "public_subnet_a_availability_zone" {
  description = "Availability Zone of the first public subnet."
  value       = aws_subnet.public_a.availability_zone
}

output "public_subnet_b_id" {
  description = "ID of the public subnet in the second Availability Zone."
  value       = aws_subnet.public_b.id
}

output "public_subnet_b_cidr" {
  description = "CIDR block of the public subnet in the second Availability Zone."
  value       = aws_subnet.public_b.cidr_block
}

output "public_subnet_b_availability_zone" {
  description = "Availability Zone of the second public subnet."
  value       = aws_subnet.public_b.availability_zone
}

output "private_subnet_a_id" {
  description = "ID of the first private subnet."
  value       = aws_subnet.private_a.id
}

output "private_subnet_a_cidr" {
  description = "IPv4 CIDR block of the first private subnet."
  value       = aws_subnet.private_a.cidr_block
}

output "private_subnet_a_availability_zone" {
  description = "Availability Zone of the first private subnet."
  value       = aws_subnet.private_a.availability_zone
}

output "private_subnet_b_id" {
  description = "ID of the second private subnet."
  value       = aws_subnet.private_b.id
}

output "private_subnet_b_cidr" {
  description = "IPv4 CIDR block of the second private subnet."
  value       = aws_subnet.private_b.cidr_block
}

output "private_subnet_b_availability_zone" {
  description = "Availability Zone of the second private subnet."
  value       = aws_subnet.private_b.availability_zone
}

output "public_route_table_id" {
  description = "ID of the public route table."
  value       = aws_route_table.public.id
}

output "private_route_table_a_id" {
  description = "Route table ID associated with the first private subnet."
  value       = aws_route_table_association.private_a.route_table_id
}

output "private_route_table_b_id" {
  description = "Route table ID associated with the second private subnet."
  value       = aws_route_table_association.private_b.route_table_id
}

output "tools_vpc_name" {
  description = "Name tag of the tools VPC."
  value       = var.tools_vpc_name
}

output "tools_vpc_id" {
  description = "ID of the tools VPC."
  value       = aws_vpc.tools.id
}

output "tools_vpc_cidr" {
  description = "IPv4 CIDR block of the tools VPC."
  value       = aws_vpc.tools.cidr_block
}

output "tools_internet_gateway_id" {
  description = "ID of the tools VPC Internet Gateway."
  value       = aws_internet_gateway.tools.id
}

output "tools_public_subnet_id" {
  description = "ID of the public subnet in the tools VPC."
  value       = aws_subnet.tools_public.id
}

output "tools_public_subnet_cidr" {
  description = "IPv4 CIDR block of the tools public subnet."
  value       = aws_subnet.tools_public.cidr_block
}

output "tools_public_subnet_availability_zone" {
  description = "Availability Zone of the tools public subnet."
  value       = aws_subnet.tools_public.availability_zone
}

output "tools_private_subnet_id" {
  description = "ID of the private subnet in the tools VPC."
  value       = aws_subnet.tools_private.id
}

output "tools_private_subnet_cidr" {
  description = "IPv4 CIDR block of the tools private subnet."
  value       = aws_subnet.tools_private.cidr_block
}

output "tools_private_subnet_availability_zone" {
  description = "Availability Zone of the tools private subnet."
  value       = aws_subnet.tools_private.availability_zone
}

output "tools_public_route_table_id" {
  description = "ID of the tools VPC public route table."
  value       = aws_route_table.tools_public.id
}

output "tools_private_route_table_id" {
  description = "ID of the tools VPC private route table."
  value       = aws_route_table.tools_private.id
}
