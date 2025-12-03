# Kitex 代码生成模板

这是为 CYGlowFlow 项目定制的 Kitex 代码生成模板，基于 CloudWeGo cwgo 模板设计，适配项目现有的架构模式。

## 📁 模板结构

```
tpl/kitex/
├── server/                    # 服务端模板
│   └── standard/             # 标准服务端模板
│       ├── main_tpl.yaml     # 主程序入口模板
│       ├── handler_tpl.yaml  # RPC 处理器模板
│       ├── service.yaml      # 业务逻辑服务模板
│       ├── service_test.yaml # 单元测试模板
│       ├── conf_tpl.yaml     # 配置管理模板
│       ├── conf_dev_tpl.yaml # 开发环境配置
│       ├── conf_test_tpl.yaml # 测试环境配置
│       ├── conf_online_tpl.yaml # 生产环境配置
│       ├── dal_init.yaml     # 数据访问层初始化
│       ├── mysql.yaml        # MySQL 数据访问模板
│       ├── redis.yaml        # Redis 缓存访问模板
│       ├── model_tpl.yaml    # 数据模型模板
│       ├── build_sh_tpl.yaml # 构建脚本模板
│       ├── bootstrap_sh_tpl.yaml # 启动脚本模板
│       ├── docker_compose.yaml # Docker Compose 配置
│       ├── readme_tpl.yaml   # 项目说明文档模板
│       └── ignore_tpl.yaml  # .gitignore 模板
└── client/                   # 客户端模板
    └── standard/            # 标准客户端模板
        ├── client_tpl.yaml   # RPC 客户端实现模板
        ├── client_init_tpl.yaml # 客户端初始化模板
        ├── default_tpl.yaml  # 默认客户端模板
        └── init_tpl.yaml    # RPC 初始化模板
```

## 🚀 使用方法

### 1. 生成服务端代码

```bash
# 使用 cwgo 生成服务端代码
cwgo server -service user -I idl/ -idl user/user.proto --template tpl/kitex/server/standard

# 或者使用 kitex 直接生成
kitex -module github.com/fuhanyang/CYGlowFlow -service user -I idl/ idl/user/user.proto --template tpl/kitex/server/standard
```

### 2. 生成客户端代码

```bash
# 生成 RPC 客户端
kitex -module github.com/fuhanyang/CYGlowFlow -I idl/ idl/user/user.proto --template tpl/kitex/client/standard
```

## 🎯 模板特性

### 服务端特性

1. **标准架构模式**
   - 遵循项目现有的 MVC 架构
   - Handler → Service → DAL 分层设计
   - 统一的错误处理和响应格式

2. **配置管理**
   - 多环境配置支持（dev/test/online）
   - YAML 格式配置文件
   - 环境变量自动切换

3. **数据访问层**
   - GORM 集成
   - Redis 缓存支持
   - 自动数据库迁移

4. **服务发现**
   - Consul 注册中心集成
   - 健康检查支持
   - 负载均衡

5. **日志系统**
   - 结构化日志
   - 日志轮转
   - 多级别日志支持

### 客户端特性

1. **统一客户端接口**
   - 标准化的 RPC 调用接口
   - 连接池管理
   - 超时控制

2. **服务发现**
   - Consul 服务发现
   - 自动故障转移
   - 连接重试机制

3. **性能优化**
   - 连接复用
   - 调用选项配置
   - 监控集成

## 📋 模板变量说明

### 服务端变量

| 变量名 | 说明 | 示例 |
|--------|------|------|
| `{{.ServiceName}}` | 服务名称 | UserService |
| `{{.ServiceName | ToLower}}` | 小写服务名 | userservice |
| `{{.Port}}` | 服务端口 | 8080 |
| `{{.ImportPath}}` | 导入路径 | github.com/fuhanyang/CYGlowFlow/rpc_gen/kitex_gen |
| `{{.Methods}}` | RPC 方法列表 | - |
| `{{.AllMethods}}` | 所有 RPC 方法 | - |

### 客户端变量

| 变量名 | 说明 | 示例 |
|--------|------|------|
| `{{.RealServiceName}}` | 真实服务名 | user.UserService |
| `{{.PkgRefName}}` | 包引用名 | user |

## 🔧 自定义配置

### 修改服务端口

在 `conf_dev_tpl.yaml`、`conf_test_tpl.yaml`、`conf_online_tpl.yaml` 中修改端口配置：

```yaml
kitex:
  address: :{{.Port}}  # 这里的 Port 变量会在生成时被替换
```

### 添加新的数据模型

在 `model_tpl.yaml` 中添加新的模型定义：

```go
type NewModel struct {
    gorm.Model
    // 添加你的字段
}
```

### 自定义业务逻辑模板

修改 `service.yaml` 中的业务逻辑模板：

```yaml
func (s *{{.Name}}Service) Run(req *{{.PkgRefName}}.{{.Req.Type}}) (resp *{{.PkgRefName}}.{{.Resp.Type}}, err error) {
    // 在这里实现你的业务逻辑
    return
}
```

## 🐳 Docker 集成

模板包含完整的 Docker Compose 配置：

```bash
# 启动开发环境
docker-compose up -d

# 构建并运行服务
sh build.sh
sh script/bootstrap.sh
```

## 🧪 测试支持

每个服务都会生成对应的单元测试模板：

```bash
# 运行测试
go test ./biz/service/...

# 运行所有测试
go test ./...
```

## 📝 最佳实践

1. **命名规范**
   - 服务名使用 PascalCase（如：UserService）
   - 方法名使用 PascalCase（如：GetUserInfo）
   - 文件名使用 snake_case（如：get_user_info.go）

2. **错误处理**
   - 使用统一的错误格式
   - 记录详细的错误日志
   - 返回用户友好的错误信息

3. **配置管理**
   - 敏感信息使用环境变量
   - 不同环境使用不同配置文件
   - 配置项添加验证规则

4. **性能优化**
   - 合理设置连接池大小
   - 使用缓存减少数据库查询
   - 添加监控和指标收集

## 🔄 更新模板

当需要更新模板时：

1. 修改对应的 `.yaml` 模板文件
2. 重新生成代码：`cwgo server --template tpl/kitex/server/standard`
3. 检查生成的代码是否符合预期
4. 提交模板更改

## 🤝 贡献指南

1. Fork 项目
2. 创建特性分支
3. 修改模板文件
4. 添加测试用例
5. 提交 Pull Request

## 📞 支持

如有问题，请：
1. 查看模板文件中的注释
2. 参考 CloudWeGo 官方文档
3. 查看项目中的示例代码
4. 提交 Issue 或联系开发团队