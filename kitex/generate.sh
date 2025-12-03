<![CDATA#!/bin/bash

# Kitex 服务快速生成脚本
# 使用方法: ./generate.sh <service_name> [port] [env]

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 打印带颜色的消息
print_info() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# 检查参数
if [ $# -lt 1 ]; then
    echo "使用方法: $0 <service_name> [port] [env]"
    echo "示例:"
    echo "  $0 user 8081 dev    # 生成用户服务，端口8081，开发环境"
    echo "  $0 order 8082 test  # 生成订单服务，端口8082，测试环境"
    echo "  $0 payment          # 生成支付服务，使用默认端口和环境"
    exit 1
fi

# 获取参数
SERVICE_NAME=$1
PORT=${2:-8080}
ENV=${3:-dev}

# 转换服务名格式
SERVICE_NAME_PASCAL=$(echo "$SERVICE_NAME" | sed 's/\b\w/\u&/g') # 首字母大写
SERVICE_NAME_LOWER=$(echo "$SERVICE_NAME" | tr '[:upper:]' '[:lower:]')   # 全小写

print_info "开始生成 Kitex 服务: $SERVICE_NAME_PASCAL"
print_info "端口: $PORT"
print_info "环境: $ENV"

# 检查 cwgo 是否安装
if ! command -v cwgo &> /dev/null; then
    print_error "cwgo 未安装，请先安装: go install github.com/cloudwego/cwgo@latest"
    exit 1
fi

# 检查 kitex 是否安装
if ! command -v kitex &> /dev/null; then
    print_error "kitex 未安装，请先安装: go install github.com/cloudwego/kitex/tool/cmd/kitex@latest"
    exit 1
fi

# 检查 IDL 文件是否存在
IDL_FILE="idl/${SERVICE_NAME_LOWER}/${SERVICE_NAME_LOWER}.proto"
if [ ! -f "$IDL_FILE" ]; then
    print_error "IDL 文件不存在: $IDL_FILE"
    print_info "请先创建 IDL 文件，或使用以下命令创建示例:"
    echo "mkdir -p idl/${SERVICE_NAME_LOWER}"
    echo "cat > $IDL_FILE << 'EOF'"
    echo "syntax = \"proto3\";"
    echo ""
    echo "package ${SERVICE_NAME_LOWER};"
    echo ""
    echo "option go_package = \"github.com/fuhanyang/CYGlowFlow/rpc_gen/kitex_gen/${SERVICE_NAME_LOWER}\";"
    echo ""
    echo "service ${SERVICE_NAME_PASCAL}Service {"
    echo "  rpc Example(ExampleReq) returns (ExampleResp) {};"
    echo "}"
    echo ""
    echo "message ExampleReq {"
    echo "  string message = 1;"
    echo "}"
    echo ""
    echo "message ExampleResp {"
    echo "  string message = 1;"
    echo "}"
    echo "EOF"
    exit 1
fi

# 创建应用目录
APP_DIR="app/${SERVICE_NAME_LOWER}"
if [ -d "$APP_DIR" ]; then
    print_warning "服务目录已存在: $APP_DIR"
    read -p "是否覆盖? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_info "取消生成"
        exit 0
    fi
    rm -rf "$APP_DIR"
fi

mkdir -p "$APP_DIR"

print_info "生成服务端代码..."

# 使用 cwgo 生成服务端代码
cd "$APP_DIR"
cwgo server \
    -service "${SERVICE_NAME_PASCAL}" \
    -I "../../idl/" \
    -idl "${SERVICE_NAME_LOWER}/${SERVICE_NAME_LOWER}.proto" \
    --template "../../tpl/kitex/server/standard" \
    -port "$PORT" \
    -module "github.com/fuhanyang/CYGlowFlow/app/${SERVICE_NAME_LOWER}"

cd ../..

print_success "服务端代码生成完成"

# 生成客户端代码（在 gateway 服务中）
print_info "生成客户端代码..."

GATEWAY_DIR="app/gateway/rpc/client/${SERVICE_NAME_LOWER}"
mkdir -p "$GATEWAY_DIR"

cd "$GATEWAY_DIR"

kitex \
    -module "github.com/fuhanyang/CYGlowFlow" \
    -I "../../../idl/" \
    "../../../idl/${SERVICE_NAME_LOWER}/${SERVICE_NAME_LOWER}.proto" \
    --template "../../../tpl/kitex/client/standard"

cd ../../../../..

print_success "客户端代码生成完成"

# 更新客户端初始化文件
print_info "更新客户端初始化..."

CLIENT_INIT_FILE="app/gateway/infra/rpc/client/init.go"

# 检查文件是否存在
if [ ! -f "$CLIENT_INIT_FILE" ]; then
    print_warning "客户端初始化文件不存在，创建新文件"
    mkdir -p "$(dirname "$CLIENT_INIT_FILE")"
    cat > "$CLIENT_INIT_FILE" << 'EOF'
package client

import (
	"sync"

	"github.com/cloudwego/kitex/pkg/klog"
	"github.com/fuhanyang/CYGlowFlow/app/gateway/conf"
)

var (
	once sync.Once
)

// InitClient initializes all RPC clients
func InitClient() {
	once.Do(func() {
		registryAddr := conf.GetConf().Hertz.RegistryAddr
		klog.Info("All RPC clients initialized successfully")
	})
}
EOF
fi

# 添加客户端变量到初始化文件
if ! grep -q "${SERVICE_NAME_LOWER}Client" "$CLIENT_INIT_FILE"; then
    # 添加变量声明
    sed -i "/var (/a\\	${SERVICE_NAME_LOWER}Client ${SERVICE_NAME_LOWER}.RPCClient" "$CLIENT_INIT_FILE"
    
    # 添加初始化代码
    sed -i "/registryAddr := conf.GetConf().Hertz.RegistryAddr/a\\		\\n		// Initialize ${SERVICE_NAME_PASCAL} client\\n		${SERVICE_NAME_LOWER}Client, err := ${SERVICE_NAME_LOWER}.NewRPCClient(\"${SERVICE_NAME_LOWER}-service\", registryAddr)\\n		if err != nil {\\n			klog.Fatalf(\"Failed to initialize ${SERVICE_NAME_LOWER} client: %v\", err)\\n		}" "$CLIENT_INIT_FILE"
fi

# 更新 RPC 导出文件
RPC_INIT_FILE="app/gateway/infra/rpc/init.go"

if [ ! -f "$RPC_INIT_FILE" ]; then
    mkdir -p "$(dirname "$RPC_INIT_FILE")"
    cat > "$RPC_INIT_FILE" << 'EOF'
package rpc

import (
	"github.com/fuhanyang/CYGlowFlow/app/gateway/infra/rpc/client"
)

// Init initializes RPC clients
func Init() {
	client.InitClient()
}
EOF
fi

# 添加客户端导出
if ! grep -q "${SERVICE_NAME_lower}Client" "$RPC_INIT_FILE"; then
    sed -i "/var (/a\\	${SERVICE_NAME_lower}Client = client.${SERVICE_NAME_lower}Client" "$RPC_INIT_FILE"
    sed -i "1a\\	${SERVICE_NAME_lower} \"github.com/fuhanyang/CYGlowFlow/app/gateway/infra/rpc/client/${SERVICE_NAME_lower}\"" "$RPC_INIT_FILE"
fi

print_success "客户端初始化更新完成"

# 创建配置文件
print_info "创建配置文件..."

CONF_DIR="app/${SERVICE_NAME_LOWER}/conf/${ENV}"
mkdir -p "$CONF_DIR"

cat > "$CONF_DIR/conf.yaml" << EOF
# ${ENV} Environment Configuration for ${SERVICE_NAME_PASCAL} Service

kitex:
  service: ${SERVICE_NAME_PASCAL}Service
  address: :${PORT}
  log_level: debug
  log_file_name: logs/${SERVICE_NAME_LOWER}.log
  log_max_size: 100
  log_max_backups: 10
  log_max_age: 7

mysql:
  dsn: user:password@tcp(localhost:3306)/${SERVICE_NAME_LOWER}_${ENV}?charset=utf8mb4&parseTime=True&loc=Local

redis:
  address: localhost:6379
  username: ""
  password: ""
  db: 0

registry:
  registry_address:
    - "localhost:8500"
  username: ""
  password: ""
EOF

print_success "配置文件创建完成"

# 创建 Docker Compose 配置
print_info "更新 Docker Compose 配置..."

if [ ! -f "app/${SERVICE_NAME_LOWER}/docker-compose.yaml" ]; then
    cat > "app/${SERVICE_NAME_LOWER}/docker-compose.yaml" << EOF
version: '3.8'

services:
  ${SERVICE_NAME_LOWER}:
    build: .
    ports:
      - "${PORT}:${PORT}"
    environment:
      - GO_ENV=${ENV}
    depends_on:
      - mysql
      - redis
      - consul
    networks:
      - ${SERVICE_NAME_LOWER}-network

  mysql:
    image: mysql:8.0
    environment:
      MYSQL_ROOT_PASSWORD: rootpassword
      MYSQL_DATABASE: ${SERVICE_NAME_LOWER}_${ENV}
      MYSQL_USER: user
      MYSQL_PASSWORD: password
    ports:
      - "3306:3306"
    volumes:
      - mysql_data:/var/lib/mysql
    networks:
      - ${SERVICE_NAME_LOWER}-network

  redis:
    image: redis:7-alpine
    ports:
      - "6379:6379"
    networks:
      - ${SERVICE_NAME_LOWER}-network

  consul:
    image: consul:latest
    ports:
      - "8500:8500"
    command: consul agent -dev -client=0.0.0.0
    networks:
      - ${SERVICE_NAME_LOWER}-network

volumes:
  mysql_data:

networks:
  ${SERVICE_NAME_LOWER}-network:
    driver: bridge
EOF
fi

print_success "Docker Compose 配置创建完成"

# 创建构建脚本
print_info "创建构建脚本..."

BUILD_SCRIPT="app/${SERVICE_NAME_LOWER}/build.sh"
cat > "$BUILD_SCRIPT" << 'EOF'
#!/bin/bash

# Build script

echo "Building service..."

# Create output directory
mkdir -p output/bin

# Build service
go build -o output/bin/service .

echo "Build completed: output/bin/service"
EOF

chmod +x "$BUILD_SCRIPT"

# 创建启动脚本
BOOTSTRAP_SCRIPT="app/${SERVICE_NAME_LOWER}/script/bootstrap.sh"
mkdir -p "$(dirname "$BOOTSTRAP_SCRIPT")"
cat > "$BOOTSTRAP_SCRIPT" << 'EOF'
#!/bin/bash

# Bootstrap script

echo "Starting service..."

# Change to script directory
cd "$(dirname "$0")"

# Change to project root
cd ../..

# Run service
./output/bin/service
EOF

chmod +x "$BOOTSTRAP_SCRIPT"

print_success "脚本创建完成"

# 创建 README
print_info "创建 README..."

cat > "app/${SERVICE_NAME_LOWER}/readme.md" << EOF
# ${SERVICE_NAME_PASCAL} Service

## Introduction

This is a microservice built with Kitex framework as part of CYGlowFlow system.

## Features

- Built with CloudWeGo Kitex framework
- GORM for database operations
- Redis for caching
- Consul for service discovery
- Structured logging with logrus
- Environment-based configuration
- Docker support

## Getting Started

### Prerequisites

- Go 1.19+
- Docker & Docker Compose
- MySQL 8.0+
- Redis 7+
- Consul

### Development Setup

1. Start development environment:
   \`\`\`bash
   docker-compose up -d
   \`\`\`

2. Run service:
   \`\`\`bash
   sh build.sh
   sh script/bootstrap.sh
   \`\`\`

### Configuration

The service supports three environments:
- \`dev\` - Development environment
- \`test\` - Testing environment  
- \`online\` - Production environment

Set environment variable \`GO_ENV\` to switch between environments.

## API Documentation

Please refer to IDL files for API definitions.
EOF

print_success "README 创建完成"

# 输出总结
echo
print_success "🎉 Kitex 服务生成完成！"
echo
echo "📁 生成的文件结构:"
echo "app/${SERVICE_NAME_LOWER}/"
echo "├── main.go                    # 主程序入口"
echo "├── handler.go                 # RPC 处理器"
echo "├── biz/service/                # 业务逻辑"
echo "├── biz/dal/                   # 数据访问层"
echo "├── conf/                      # 配置文件"
echo "├── script/                    # 脚本文件"
echo "├── build.sh                   # 构建脚本"
echo "├── docker-compose.yaml        # Docker 配置"
echo "└── readme.md                  # 项目说明"
echo
echo "🚀 下一步操作:"
echo "1. 实现业务逻辑: app/${SERVICE_NAME_LOWER}/biz/service/"
echo "2. 配置数据库: app/${SERVICE_NAME_LOWER}/conf/${ENV}/conf.yaml"
echo "3. 启动依赖服务: cd app/${SERVICE_NAME_LOWER} && docker-compose up -d"
echo "4. 构建并运行: cd app/${SERVICE_NAME_LOWER} && sh build.sh && sh script/bootstrap.sh"
echo
print_info "客户端代码已生成到: app/gateway/infra/rpc/client/${SERVICE_NAME_LOWER}/"
print_info "记得在 gateway 服务中实现对应的 HTTP 接口"
echo
print_success "祝您开发愉快！🎯"