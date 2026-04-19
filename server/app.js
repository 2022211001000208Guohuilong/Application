const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const compression = require('compression');
const rateLimit = require('express-rate-limit');
require('dotenv').config();

const app = express();
const PORT = process.env.PORT || 3000;

// 中间件配置
app.use(helmet()); // 安全头设置
app.use(compression()); // 响应压缩
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || ['http://localhost:8000'],
  credentials: true
}));

// 请求频率限制
const limiter = rateLimit({
  windowMs: 15 * 60 * 1000, // 15分钟
  max: 100, // 每个IP最多100次请求
  message: {
    code: 429,
    message: '请求过于频繁，请稍后再试',
    data: null
  }
});
app.use(limiter);

// 解析JSON请求体
app.use(express.json({ limit: '10mb' }));
app.use(express.urlencoded({ extended: true }));

// 路由导入
const categoryRoutes = require('./routes/category');
const goodsRoutes = require('./routes/goods');
const noticeRoutes = require('./routes/notice');

// 路由注册
app.use('/api/category', categoryRoutes);
app.use('/api/goods', goodsRoutes);
app.use('/api/notice', noticeRoutes);

// 健康检查接口
app.get('/health', (req, res) => {
  res.json({
    code: 200,
    message: '服务正常运行',
    data: {
      timestamp: new Date().toISOString(),
      version: '1.0.0'
    }
  });
});

// 404处理
app.use('*', (req, res) => {
  res.status(404).json({
    code: 404,
    message: '接口不存在',
    data: null,
    timestamp: new Date().toISOString()
  });
});

// 全局错误处理
app.use((err, req, res, next) => {
  console.error('服务器错误:', err);
  
  res.status(500).json({
    code: 500,
    message: '服务器内部错误',
    data: null,
    timestamp: new Date().toISOString()
  });
});

// 启动服务器
app.listen(PORT, () => {
  console.log(`服务器运行在端口 ${PORT}`);
  console.log(`健康检查地址: http://localhost:${PORT}/health`);
});

module.exports = app;