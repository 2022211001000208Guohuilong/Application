# 邻物交换平台 (Neighbor Exchange Platform)

## 测试账号
1	13800138000
2	zhangsan@example.com
3	13700137000
4	shenzhen_chen@163.com
5	cd_liaiyi@qq.com
6	hangzhou_liu@126.com
7	wh_wang@hotmail.com
8	xian_ma@gmail.com
13	123

## 项目简介

邻物交换平台是一个基于HarmonyOS开发的社区闲置物品交换应用，旨在帮助社区居民方便地交换闲置物品，促进资源共享和社区互动。应用采用前后端分离架构，前端使用HarmonyOS ArkTS开发，后端使用Node.js Express框架。

## 功能特性

### 前端功能 (HarmonyOS ArkTS)
- **首页展示**: 分类导航、推荐商品瀑布流、搜索功能
- **闲置发布**: 支持发布闲置物品，包含图片上传、价格设置、新旧程度选择
- **智能搜索**: 支持关键词搜索、分类筛选、价格区间筛选
- **分类导航**: 横向滚动分类快速入口
- **平台公告**: 置顶公告展示
- **个人中心**: 用户信息管理、我的发布、消息通知
- **响应式布局**: 适配不同屏幕尺寸（手机、平板、2in1设备）

### 后端功能 (Node.js API)
- **RESTful API**: 完整的商品、分类、公告管理接口
- **用户认证**: 基于Token的用户认证系统
- **数据验证**: 使用Joi进行参数验证
- **安全防护**: Helmet安全头、CORS、请求频率限制
- **错误处理**: 统一的错误响应格式
- **模拟数据**: 完整的模拟数据生成

## 技术栈

### 前端技术
- **HarmonyOS**: 4.0.0+
- **ArkTS**: TypeScript语法扩展
- **ArkUI**: 声明式UI框架
- **组件库**: @ComponentV2, @Builder, @State, @Prop, @Link等
- **网络请求**: @ohos/axios
- **权限管理**: ohos.permission.INTERNET, ohos.permission.LOCATION等

### 后端技术
- **Node.js**: 18.0.0+
- **Express**: Web应用框架
- **MySQL**: 数据库存储（使用mysql2驱动）
- **Joi**: 数据验证库
- **Helmet**: 安全防护中间件
- **CORS**: 跨域资源共享
- **Winston**: 日志管理
- **Compression**: 响应压缩

## 项目结构

```
项目根目录/
├── AppScope/                          # 应用全局配置
│   ├── resources/                     # 全局资源文件
│   └── app.json5                      # 应用配置
├── entry/                             # HarmonyOS应用入口模块
│   ├── src/main/ets/
│   │   ├── components/                # 公共组件
│   │   ├── entryability/              # 应用能力
│   │   │   └── EntryAbility.ets       # 主应用能力
│   │   ├── entrybackupability/        # 备份能力
│   │   │   └── EntryBackupAbility.ets # 备份应用能力
│   │   ├── models/                    # 数据模型
│   │   │   ├── Address.ets            # 地址模型
│   │   │   ├── DraftData.ets          # 草稿数据管理
│   │   │   ├── global.ets             # 全局类型定义
│   │   │   ├── Goods.ets              # 商品模型
│   │   │   ├── User.ets               # 用户模型
│   │   │   └── UserPreferences.ets    # 用户偏好设置
│   │   ├── pages/tabsPage/            # 页面组件
│   │   │   ├── AddIdle.ets            # 发布闲置页面
│   │   │   ├── HomePage.ets           # 首页
│   │   │   ├── InteractionSquarePage.ets # 互动广场页面
│   │   │   ├── MessagePage.ets        # 消息页面
│   │   │   └── MinePage.ets           # 我的页面
│   │   ├── services/                  # 服务层
│   │   │   └── ApiService.ets         # API服务封装
│   │   └── utils/                     # 工具类
│   │       └── ResourceUtil.ets       # 资源工具类
│   ├── resources/                     # 模块资源
│   └── module.json5                   # 模块配置
├── server/                            # Node.js后端服务
│   ├── app.js                         # 服务器入口
│   ├── routes/                        # 路由文件
│   │   ├── category.js                # 分类相关接口
│   │   ├── goods.js                   # 商品相关接口
│   │   └── notice.js                  # 公告相关接口
│   ├── package.json                   # 依赖配置
│   └── .env.example                   # 环境变量示例
├── docs/                              # 文档
│   ├── API_INTERFACE_REQUIREMENTS.md  # API接口文档
│   └── DEPLOYMENT_GUIDE.md            # 部署指南
├── oh_modules/                        # HarmonyOS依赖包
├── hvigor/                            # 构建配置
├── .idea/                             # IDE配置
├── build-profile.json5                # 构建配置文件
├── oh-package.json5                   # 包管理配置
├── oh-package-lock.json5              # 包锁定文件
├── hvigorfile.ts                      # 构建脚本
├── local.properties                   # 本地属性配置
├── README.md                          # 项目说明文档
└── IMPLEMENTATION_GUIDE.md            # 实现指南
```

## 快速开始

### 1. 前端运行 (HarmonyOS)

#### 环境要求
- HarmonyOS DevEco Studio 4.0+
- HarmonyOS SDK API 9+
- Node.js 18.0+

#### 步骤
1. 克隆项目到本地
2. 使用DevEco Studio打开项目根目录
3. 等待项目同步和依赖下载完成
4. 配置模拟器或连接真机设备
5. 点击运行按钮启动应用

### 2. 后端运行 (Node.js)

#### 环境要求
- Node.js 18.0+
- MySQL 8.0+

#### 步骤
1. 进入 `server` 目录：
   ```bash
   cd server
   ```

2. 安装依赖：
   ```bash
   npm install
   ```

3. 配置环境变量：
   ```bash
   cp .env.example .env
   ```
   编辑 `.env` 文件，配置数据库连接信息：
   ```env
   DB_HOST=localhost
   DB_PORT=3306
   DB_USER=root
   DB_PASSWORD=your_password
   DB_NAME=neighbor_exchange
   PORT=3000
   ```

4. 创建数据库：
   ```sql
   CREATE DATABASE neighbor_exchange;
   ```

5. 启动服务器：
   ```bash
   npm start
   # 或开发模式（自动重启）
   npm run dev
   ```

6. 访问健康检查接口：
   ```
   http://localhost:3000/health
   ```

## API接口说明

### 分类接口
- `GET /api/category/list` - 获取分类列表
- `GET /api/category/:id` - 获取分类详情

### 商品接口
- `GET /api/goods/recommend` - 获取推荐商品
- `GET /api/goods/search` - 搜索商品
- `GET /api/goods/:id` - 获取商品详情
- `POST /api/goods/add` - 添加商品
- `PUT /api/goods/:id` - 更新商品
- `DELETE /api/goods/:id` - 删除商品

### 公告接口
- `GET /api/notice/top` - 获取置顶公告
- `GET /api/notice/list` - 获取公告列表
- `GET /api/notice/:id` - 获取公告详情

### 用户接口
- `POST /api/user/login` - 用户登录
- `POST /api/user/register` - 用户注册
- `GET /api/user/profile` - 获取用户信息
- `PUT /api/user/profile` - 更新用户信息

详细接口文档请参考：[docs/API_INTERFACE_REQUIREMENTS.md](./docs/API_INTERFACE_REQUIREMENTS.md)

## 核心功能实现

### 首页功能
- **分类导航**: 横向滚动展示商品分类，支持点击切换
- **推荐商品**: 瀑布流布局展示热门商品，支持下拉刷新
- **搜索功能**: 支持关键词搜索和分类筛选
- **平台公告**: 轮播展示重要通知信息

### 闲置发布功能
- **多图上传**: 支持选择多张图片上传
- **位置获取**: 自动获取当前位置信息
- **分类选择**: 下拉选择商品分类
- **新旧程度**: 选择商品新旧程度（全新、良好、一般、较差）
- **交换类型**: 选择交换方式（可换、可卖、可换可卖）

### 搜索功能
- **多条件筛选**: 价格区间、新旧程度、排序方式
- **实时搜索**: 关键词即时匹配
- **分类搜索**: 按商品分类筛选
- **分页加载**: 支持无限滚动加载更多

### 数据管理
- **状态管理**: 使用@State、@Local实现响应式数据
- **异步加载**: 模拟API调用和数据加载
- **错误处理**: 完善的错误提示和重试机制
- **本地存储**: 使用AppStorageV2进行数据持久化

## 权限配置

应用需要以下权限（在module.json5中配置）：
- `ohos.permission.INTERNET` - 网络访问权限
- `ohos.permission.APPROXIMATELY_LOCATION` - 大致位置权限
- `ohos.permission.LOCATION` - 精确位置权限
- `ohos.permission.READ_IMAGEVIDEO` - 读取图片视频权限
- `ohos.permission.WRITE_IMAGEVIDEO` - 写入图片视频权限

## 开发注意事项

### 前端开发
1. **组件设计**: 使用@ComponentV2替代@Component以获得更好的性能
2. **状态管理**: 合理使用@State、@Prop、@Link进行状态管理
3. **生命周期**: 注意组件生命周期和内存管理
4. **UI规范**: 遵循HarmonyOS UI设计规范
5. **权限申请**: 在module.json5中正确配置权限声明

### 后端开发
1. **参数验证**: 所有接口必须使用Joi进行参数验证
2. **错误处理**: 实现统一的错误处理机制
3. **安全防护**: 生产环境必须启用HTTPS和安全头
4. **性能优化**: 数据库查询优化和Redis缓存
5. **日志记录**: 使用Winston进行结构化日志记录

## 性能优化

### 前端优化
- **图片懒加载**: 使用LazyImage组件延迟加载非可视区域图片
- **组件复用**: 提取公共组件减少重复代码
- **状态缓存**: 合理使用AppStorageV2缓存数据
- **渲染优化**: 避免不必要的组件重新渲染

### 后端优化
- **数据库索引**: 为常用查询字段建立索引
- **连接池**: 使用数据库连接池提高性能
- **缓存策略**: 使用Redis缓存热点数据
- **响应压缩**: 启用Gzip压缩减少传输体积

## 部署指南

### 前端部署
1. 使用DevEco Studio打包应用
2. 配置应用签名证书
3. 上传到华为应用市场或自有渠道
4. 配置应用权限和隐私政策

### 后端部署
1. 配置生产环境变量
2. 使用PM2进行进程管理
3. 配置Nginx反向代理
4. 设置SSL证书启用HTTPS
5. 配置监控和日志系统

详细部署步骤请参考：[DEPLOYMENT_GUIDE.md](./DEPLOYMENT_GUIDE.md)

## 测试账号

为了方便测试，系统提供了以下测试账号：

| 用户名/手机号 | 密码 | 备注 |
|--------------|------|------|
| 13800138000 | 123456 | 测试用户1 |
| 13700137000 | 123456 | 测试用户2 |
| 13600136000 | 123456 | 测试用户3 |

## 常见问题

### Q: 如何修改API服务器地址？
A: 在 `entry/src/main/ets/services/ApiService.ets` 中修改 `BASE_URL` 常量

### Q: 如何添加新的商品分类？
A: 在 `server/routes/category.js` 的 `mockCategories` 数组中添加新分类，并重启服务器

### Q: 如何自定义搜索筛选条件？
A: 修改 `SearchResultPage.ets` 中的 `FilterCondition` 接口和筛选面板组件

### Q: 应用无法获取位置信息？
A: 检查设备是否已开启位置权限，并在module.json5中正确配置位置权限

### Q: 图片上传失败？
A: 检查是否已授予读写图片视频权限，并确认图片格式和大小符合要求

## 贡献指南

我们欢迎任何形式的贡献！请按以下步骤进行：

1. **Fork 本项目**
2. **创建功能分支**
   ```bash
   git checkout -b feature/your-feature-name
   ```
3. **提交代码变更**
   ```bash
   git commit -m "feat: add your feature description"
   ```
4. **推送分支**
   ```bash
   git push origin feature/your-feature-name
   ```
5. **创建 Pull Request**

### 提交规范
- `feat`: 新功能
- `fix`: 修复bug
- `docs`: 文档更新
- `style`: 代码格式调整
- `refactor`: 代码重构
- `test`: 测试相关
- `chore`: 构建过程或辅助工具变动

## 许可证

MIT License

## 联系方式

如有问题或建议，请通过以下方式联系：

- **项目仓库**: [GitHub Repository URL]
- **问题反馈**: [Issues Page]
- **邮箱**: [your-email@example.com]

---

**感谢使用邻物交换平台！** 🎉

希望这个应用能够帮助您更好地管理闲置物品，促进社区资源共享和交流。