# 部署指南

## 项目完成情况

✅ **已完成的功能模块:**

### 前端 (HarmonyOS ArkTS)
1. **HomePage.ets** - 首页主页面
   - 分类导航横向滚动
   - 推荐商品瀑布流展示
   - 搜索功能入口
   - 平台公告展示

2. **SearchResultPage.ets** - 搜索结果页面
   - 多条件筛选（价格、新旧、排序）
   - 分页加载功能
   - 筛选面板交互

3. **ApiService.ets** - API服务封装
   - 统一的网络请求管理
   - 模拟数据生成
   - 错误处理机制

### 后端 (Node.js)
1. **完整的RESTful API服务**
   - 分类管理接口
   - 商品管理接口
   - 公告管理接口

2. **安全防护**
   - Helmet安全头
   - CORS跨域支持
   - 请求频率限制

3. **数据验证**
   - Joi参数验证
   - 统一的错误响应

## 部署步骤

### 第一步：前端部署 (HarmonyOS)

1. **导入项目到DevEco Studio**
   ```bash
   # 打开DevEco Studio
   # 选择 "Open Existing Project"
   # 选择项目中的 entry 目录
   ```

2. **配置构建环境**
   - 确保HarmonyOS SDK版本 ≥ 4.0.0
   - 配置签名证书
   - 设置应用包名和版本信息

3. **修改API配置**
   ```typescript
   // 在 entry/src/main/ets/services/ApiService.ets 中
   const API_CONFIG = {
     BASE_URL: 'http://your-actual-api-server.com/api', // 修改为实际API地址
     TIMEOUT: 10000,
     RETRY_COUNT: 3
   };
   ```

4. **构建和测试**
   - 选择目标设备（模拟器或真机）
   - 点击 "Build" → "Build HAP(s)"
   - 安装并测试应用功能

### 第二步：后端部署 (Node.js)

1. **环境准备**
   ```bash
   # 确保Node.js版本 ≥ 18.0.0
   node --version
   
   # 进入server目录
   cd server
   
   # 安装依赖
   npm install
   ```

2. **配置环境变量**
   ```bash
   # 复制环境配置文件
   cp .env.example .env
   
   # 编辑配置文件
   # 修改数据库连接、端口等配置
   ```

3. **数据库设置**
   ```sql
   -- 创建数据库（如果使用真实数据库）
   CREATE DATABASE homepage_db;
   
   -- 导入表结构（参考docs/API_INTERFACE_REQUIREMENTS.md）
   ```

4. **启动服务**
   ```bash
   # 开发模式
   npm run dev
   
   # 生产模式
   npm start
   
   # 或使用PM2
   npm install -g pm2
   pm2 start app.js --name homepage-api
   ```

### 第三步：前后端联调

1. **测试API连通性**
   ```bash
   # 测试健康检查接口
   curl http://localhost:3000/health
   
   # 测试分类接口
   curl http://localhost:3000/api/category/list
   ```

2. **前端配置API地址**
   - 确保前端应用的API配置指向正确的后端地址
   - 测试首页数据加载
   - 测试搜索功能

## 生产环境部署

### 前端生产部署

1. **应用打包**
   - 在DevEco Studio中选择Release模式
   - 生成签名的HAP文件
   - 上传到华为应用市场

2. **应用发布**
   - 提交应用审核
   - 配置应用描述和截图
   - 设置发布渠道

### 后端生产部署

1. **服务器准备**
   ```bash
   # 推荐使用云服务器（华为云、阿里云等）
   # 配置安全组，开放3000端口（或自定义端口）
   ```

2. **环境配置**
   ```bash
   # 安装Node.js和PM2
   curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
   sudo apt-get install -y nodejs
   sudo npm install -g pm2
   ```

3. **部署应用**
   ```bash
   # 克隆代码
   git clone your-repo-url
   cd your-repo/server
   
   # 安装依赖
   npm install --production
   
   # 配置生产环境变量
   vim .env
   
   # 启动服务
   pm2 start app.js --name homepage-api
   pm2 startup
   pm2 save
   ```

4. **Nginx配置（可选）**
   ```nginx
   server {
       listen 80;
       server_name your-domain.com;
       
       location /api {
           proxy_pass http://localhost:3000;
           proxy_set_header Host $host;
           proxy_set_header X-Real-IP $remote_addr;
       }
   }
   ```

5. **SSL证书配置**
   ```bash
   # 使用Let's Encrypt获取免费SSL证书
   sudo apt install certbot python3-certbot-nginx
   sudo certbot --nginx -d your-domain.com
   ```

## 监控和维护

### 日志管理
```bash
# 查看应用日志
pm2 logs homepage-api

# 查看错误日志
tail -f ~/.pm2/logs/homepage-api-error.log
```

### 性能监控
```bash
# 安装监控工具
npm install -g clinic

# 性能分析
clinic doctor -- node app.js
```

### 数据库备份
```bash
# 创建备份脚本
mysqldump -u username -p homepage_db > backup_$(date +%Y%m%d).sql

# 设置定时备份（crontab）
0 2 * * * /path/to/backup_script.sh
```

## 故障排除

### 常见问题

**Q: 前端无法连接后端API**
A: 检查后端服务是否正常运行，确认API地址配置正确

**Q: 分类或商品数据不显示**
A: 检查数据库连接，确认表结构和数据正确

**Q: 搜索功能无结果**
A: 检查搜索接口参数和数据库查询条件

**Q: 应用启动失败**
A: 检查HarmonyOS SDK版本和依赖配置

### 调试工具

1. **前端调试**
   - 使用DevEco Studio的调试功能
   - 查看控制台日志输出

2. **后端调试**
   - 使用Postman测试API接口
   - 查看服务器日志文件

## 扩展开发

### 添加新功能
1. 在前端创建新的.ets页面文件
2. 在main_pages.json中注册新页面
3. 在后端添加对应的API接口
4. 更新数据库表结构（如需要）

### 性能优化建议
1. 前端：使用图片懒加载和缓存策略
2. 后端：添加Redis缓存和数据库索引
3. 网络：启用CDN加速静态资源

## 技术支持

如遇部署问题，请参考：
- HarmonyOS官方文档
- Node.js官方文档
- 项目README.md文件
- API接口文档 (docs/API_INTERFACE_REQUIREMENTS.md)