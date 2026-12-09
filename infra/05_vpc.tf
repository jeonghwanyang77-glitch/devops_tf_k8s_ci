# ───────────────────────────
# VPC
# ───────────────────────────
resource "aws_vpc" "main" {
  cidr_block           = var.vpc_cidr
  enable_dns_hostnames = true
  enable_dns_support   = true
  tags = {
    Name = "${local.cluster_name}-vpc"
  }
}

# ───────────────────────────
# IGW
# ───────────────────────────
resource "aws_internet_gateway" "public" {
  vpc_id = aws_vpc.main.id
  tags = {
    Name = "${local.cluster_name}-igw"
  }
}

# ───────────────────────────
# subnet
# ───────────────────────────
# public
resource "aws_subnet" "public" {
  # 멀티 az (2개)
  for_each                = local.public_subnets
  availability_zone       = each.value.az
  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value.cidr
  map_public_ip_on_launch = true
  tags = {
    Name = "${local.cluster_name}-public-${upper(each.key)}"
    # 커스텀 표시 -> 쿠버네티스 식별
    "kubernetes.io/role/elb" = "1"
  }
}

# private application
resource "aws_subnet" "app" {
  for_each                = local.app_subnets
  availability_zone       = each.value.az
  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value.cidr
  map_public_ip_on_launch = false
  tags = {
    Name = "${local.cluster_name}-app-${upper(each.key)}"
    # 커스텀 표시 -> 쿠버네티스 식별
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# private db/rds
resource "aws_subnet" "db" {
  for_each                = local.db_subnets
  availability_zone       = each.value.az
  vpc_id                  = aws_vpc.main.id
  cidr_block              = each.value.cidr
  map_public_ip_on_launch = false
  tags = {
    Name = "${local.cluster_name}-db-${upper(each.key)}"
    # 커스텀 표시 -> 쿠버네티스 식별
    "kubernetes.io/role/internal-elb" = "1"
  }
}

# ───────────────────────────
# nat gateway
# ───────────────────────────
# eip
resource "aws_eip" "nat" {
  # AZ중 a동만 설정 => 반복 1회 축소 (비용 절감, 빠른 인프라 구성, 실습용)
  for_each   = { for key, subnet in aws_subnet.public : key => subnet if key == "a" }
  domain     = "vpc"
  depends_on = [aws_internet_gateway.public]
  tags = {
    Name = "${local.cluster_name}-nat-eip-${upper(each.key)}"
  }
}

resource "aws_nat_gateway" "nat" {
  # AZ중 a동만 설정 => 반복 1회 축소 (비용 절감, 빠른 인프라 구성, 실습용)
  for_each      = { for key, subnet in aws_subnet.public : key => subnet if key == "a" }
  allocation_id = aws_eip.nat[each.key].id
  subnet_id     = each.value.id
  depends_on    = [aws_internet_gateway.public]
  tags = {
    Name = "${local.cluster_name}-nat-gw-${upper(each.key)}"
  }
}

# ───────────────────────────
# route table/association
# ───────────────────────────
# public
resource "aws_route_table" "public" {
  vpc_id = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.public.id
  }
  tags = {
    Name = "${local.cluster_name}-public-rt"
  }
}
# public association
resource "aws_route_table_association" "public" {
  for_each       = aws_subnet.public
  subnet_id      = each.value.id
  route_table_id = aws_route_table.public.id
}

# private app
resource "aws_route_table" "app" {
  for_each = aws_subnet.app
  vpc_id   = aws_vpc.main.id
  route {
    cidr_block = "0.0.0.0/0"
    #gateway_id = aws_nat_gateway.nat[each.key].id
    # a동의 서브넷, c동의 서브넷 모두 a동에 nat에 연결
    gateway_id = aws_nat_gateway.nat["a"].id
  }
  tags = {
    Name = "${local.cluster_name}-private-rt-${upper(each.key)}"
  }
}
# private app route table association
resource "aws_route_table_association" "app" {
  for_each       = aws_subnet.app
  subnet_id      = each.value.id
  route_table_id = aws_route_table.app[each.key].id
}

# private db
resource "aws_route_table" "db" {
  for_each = aws_subnet.db
  vpc_id   = aws_vpc.main.id
  tags = {
    Name = "${local.cluster_name}-db-rt"
  }
}
# private db route table association
resource "aws_route_table_association" "db" {
  for_each       = aws_subnet.db
  subnet_id      = each.value.id
  route_table_id = aws_route_table.db[each.key].id
}