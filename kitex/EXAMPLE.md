# Kitex 模板使用示例

本文档展示如何使用定制的 Kitex 模板快速生成微服务代码。

## 📋 前提条件

1. 安装 cwgo 工具：
```bash
go install github.com/cloudwego/cwgo@latest
```

2. 安装 kitex 工具：
```bash
go install github.com/cloudwego/kitex/tool/cmd/kitex@latest
```

## 🚀 示例：创建用户服务

### 1. 定义 IDL

创建 `idl/user/user.proto`：

```protobuf
syntax = "proto3";

package user;

option go_package = "github.com/fuhanyang/CYGlowFlow/rpc_gen/kitex_gen/user";

// 用户服务
service UserService {
  // 用户注册
  rpc Register(RegisterReq) returns (RegisterResp) {}
  
  // 用户登录
  rpc Login(LoginReq) returns (LoginResp) {}
  
  // 获取用户信息
  rpc GetUserInfo(GetUserInfoReq) returns (GetUserInfoResp) {}
  
  // 更新用户信息
  rpc UpdateUserInfo(UpdateUserInfoReq) returns (UpdateUserInfoResp) {}
}

// 注册请求
message RegisterReq {
  string account_num = 1;
  string name = 2;
  string email = 3;
  string password = 4;
  string phone = 5;
}

// 注册响应
message RegisterResp {
  int32 code = 1;
  string msg = 2;
  UserInfo data = 3;
}

// 登录请求
message LoginReq {
  string account_num = 1;
  string password = 2;
}

// 登录响应
message LoginResp {
  int32 code = 1;
  string msg = 2;
  string token = 3;
  UserInfo data = 4;
}

// 获取用户信息请求
message GetUserInfoReq {
  int64 account_num = 1;
}

// 获取用户信息响应
message GetUserInfoResp {
  int32 code = 1;
  string msg = 2;
  UserInfo data = 3;
}

// 更新用户信息请求
message UpdateUserInfoReq {
  int64 account_num = 1;
  string name = 2;
  string email = 3;
  string phone = 4;
  string desc = 5;
  string avatar_url = 6;
}

// 更新用户信息响应
message UpdateUserInfoResp {
  int32 code = 1;
  string msg = 2;
  UserInfo data = 3;
}

// 用户信息
message UserInfo {
  int64 account_num = 1;
  string name = 2;
  string email = 3;
  string phone = 4;
  string desc = 5;
  string avatar_url = 6;
  string created_at = 7;
  string updated_at = 8;
}
```

### 2. 生成服务端代码

```bash
# 进入项目根目录
cd /path/to/CYGlowFlow

# 使用 cwgo 生成服务端代码
cwgo server -service user -I idl/ -idl user/user.proto --template tpl/kitex/server/standard -port 8081
```

### 3. 生成的文件结构

执行后，会生成以下文件结构：

```
app/user/
├── main.go                    # 主程序入口（由 main_tpl.yaml 生成）
├── handler.go                 # RPC 处理器（由 handler_tpl.yaml 生成）
├── biz/
│   ├── service/
│   │   ├── register.go        # 注册业务逻辑（由 service.yaml 生成）
│   │   ├── register_test.go    # 注册单元测试（由 service_test.yaml 生成）
│   │   ├── login.go           # 登录业务逻辑
│   │   ├── login_test.go      # 登录单元测试
│   │   ├── get_user_info.go   # 获取用户信息业务逻辑
│   │   ├── get_user_info_test.go # 获取用户信息单元测试
│   │   ├── update_user_info.go # 更新用户信息业务逻辑
│   │   └── update_user_info_test.go # 更新用户信息单元测试
│   └── dal/
│       ├── init.go            # 数据访问层初始化（由 dal_init.yaml 生成）
│       ├── mysql/
│       │   ├── init.go        # MySQL 初始化（由 mysql.yaml 生成）
│       │   └── model/
│       │       └── user.go    # 用户模型（由 model_tpl.yaml 生成）
│       └── redis/
│           └── init.go        # Redis 初始化（由 redis.yaml 生成）
├── conf/
│   ├── conf.go                # 配置管理（由 conf_tpl.yaml 生成）
│   ├── dev/
│   │   └── conf.yaml          # 开发环境配置（由 conf_dev_tpl.yaml 生成）
│   ├── test/
│   │   └── conf.yaml          # 测试环境配置（由 conf_test_tpl.yaml 生成）
│   └── online/
│       └── conf.yaml          # 生产环境配置（由 conf_online_tpl.yaml 生成）
├── script/
│   └── bootstrap.sh           # 启动脚本（由 bootstrap_sh_tpl.yaml 生成）
├── build.sh                   # 构建脚本（由 build_sh_tpl.yaml 生成）
├── docker-compose.yaml         # Docker 配置（由 docker_compose.yaml 生成）
├── readme.md                  # 项目说明（由 readme_tpl.yaml 生成）
├── .gitignore                 # Git 忽略文件（由 ignore_tpl.yaml 生成）
├── go.mod
├── go.sum
└── user                       # 编译后的可执行文件
```

### 4. 生成客户端代码

```bash
# 在 gateway 服务中生成用户服务客户端
cd app/gateway

# 生成客户端代码
kitex -module github.com/fuhanyang/CYGlowFlow -I ../../idl/ ../../idl/user/user.proto --template ../../tpl/kitex/client/standard
```

### 5. 实现业务逻辑

编辑生成的业务逻辑文件，例如 `biz/service/register.go`：

```go
package service

import (
	"context"
	"crypto/md5"
	"fmt"
	"time"

	"github.com/cloudwego/kitex/pkg/klog"
	"github.com/fuhanyang/CYGlowFlow/app/user/biz/dal/mysql/model"
	"github.com/fuhanyang/CYGlowFlow/app/user/biz/dal/redis"
	user "github.com/fuhanyang/CYGlowFlow/rpc_gen/kitex_gen/user"
	"gorm.io/gorm"
)

type RegisterService struct {
	ctx context.Context
}

func NewRegisterService(ctx context.Context) *RegisterService {
	return &RegisterService{ctx: ctx}
}

func (s *RegisterService) Run(req *user.RegisterReq) (resp *user.RegisterResp, err error) {
	// 1. 验证请求数据
	if req.AccountNum == "" || req.Name == "" || req.Email == "" || req.Password == "" {
		return &user.RegisterResp{
			Code: 400,
			Msg:  "参数不能为空",
		}, nil
	}

	// 2. 检查用户是否已存在
	var existingUser model.User
	err = mysql.DB.Where("account_num = ? OR email = ?", req.AccountNum, req.Email).First(&existingUser).Error
	if err == nil {
		return &user.RegisterResp{
			Code: 409,
			Msg:  "用户已存在",
		}, nil
	}
	if err != gorm.ErrRecordNotFound {
		klog.Errorf("查询用户失败: %v", err)
		return &user.RegisterResp{
			Code: 500,
			Msg:  "系统错误",
		}, nil
	}

	// 3. 密码加密
	hashedPassword := fmt.Sprintf("%x", md5.Sum([]byte(req.Password)))

	// 4. 创建用户
	newUser := model.User{
		AccountNum: time.Now().Unix(), // 简单生成账号，实际应该更复杂
		Name:       req.Name,
		Email:      req.Email,
		Phone:      req.Phone,
		Password:   hashedPassword,
		Status:     1,
		CreatedAt:  time.Now(),
		UpdatedAt:  time.Now(),
	}

	err = mysql.DB.Create(&newUser).Error
	if err != nil {
		klog.Errorf("创建用户失败: %v", err)
		return &user.RegisterResp{
			Code: 500,
			Msg:  "注册失败",
		}, nil
	}

	// 5. 缓存用户信息
	userInfo := &user.UserInfo{
		AccountNum: newUser.AccountNum,
		Name:       newUser.Name,
		Email:      newUser.Email,
		Phone:      newUser.Phone,
		Desc:       newUser.Desc,
		AvatarUrl:  newUser.AvatarUrl,
		CreatedAt:  newUser.CreatedAt.Format(time.RFC3339),
		UpdatedAt:  newUser.UpdatedAt.Format(time.RFC3339),
	}

	// 返回成功响应
	return &user.RegisterResp{
		Code: 200,
		Msg:  "注册成功",
		Data: userInfo,
	}, nil
}
```

### 6. 配置环境变量

创建 `.env` 文件：

```bash
GO_ENV=dev
```

### 7. 启动服务

```bash
# 启动依赖服务（MySQL、Redis、Consul）
docker-compose up -d

# 构建服务
sh build.sh

# 启动服务
sh script/bootstrap.sh
```

## 🧪 测试服务

### 1. 单元测试

```bash
# 运行所有测试
go test ./...

# 运行特定服务测试
go test ./biz/service/...

# 运行测试并查看覆盖率
go test -cover ./biz/service/
```

### 2. 集成测试

创建测试客户端：

```go
package main

import (
	"context"
	"fmt"
	"log"

	user "github.com/fuhanyang/CYGlowFlow/rpc_gen/kitex_gen/user"
)

func main() {
	// 创建客户端
	client, err := user.NewClient("user-service")
	if err != nil {
		log.Fatal(err)
	}

	// 测试注册
	resp, err := client.Register(context.Background(), &user.RegisterReq{
		AccountNum: "test001",
		Name:       "测试用户",
		Email:      "test@example.com",
		Password:   "123456",
		Phone:      "13800138000",
	})
	if err != nil {
		log.Fatal(err)
	}

	fmt.Printf("注册结果: %+v\n", resp)
}
```

## 📝 常见问题

### 1. 模板变量未替换

确保在生成代码时正确传递了变量：

```bash
cwgo server -service user -port 8081 -template tpl/kitex/server/standard
```

### 2. 导入路径错误

检查 `go.mod` 文件中的模块名是否正确：

```go
module github.com/fuhanyang/CYGlowFlow
```

### 3. 配置文件找不到

确保配置文件在正确的路径：

```
app/user/conf/dev/conf.yaml
```

### 4. 数据库连接失败

检查 `conf/dev/conf.yaml` 中的数据库配置：

```yaml
mysql:
  dsn: user:password@tcp(localhost:3306)/user_dev?charset=utf8mb4&parseTime=True&loc=Local
```

## 🔄 更新代码

当 IDL 文件发生变化时，重新生成代码：

```bash
# 重新生成服务端代码
cwgo server -service user -I idl/ -idl user/user.proto --template tpl/kitex/server/standard -force

# 重新生成客户端代码
kitex -module github.com/fuhanyang/CYGlowFlow -I idl/ idl/user/user.proto --template tpl/kitex/client/standard -force
```

注意：使用 `-force` 参数会覆盖现有文件，请确保已备份重要代码。