# Node.js 接口要求文档

## 概述
本文档定义了HarmonyOS首页模块所需的Node.js后端接口规范。所有接口应遵循RESTful设计原则，使用JSON格式进行数据交换。

## 基础配置
- **API地址**: `http://your-api-server.com/api`
- **请求格式**: JSON
- **响应格式**: JSON
- **字符编码**: UTF-8
- **超时时间**: 10秒

## 统一响应格式
```json
{
  "code": 200,
  "message": "success",
  "data": {},
  "timestamp": "2024-01-15T10:30:00Z"
}
```

**状态码说明:**
- 200: 成功
- 400: 请求参数错误
- 401: 未授权
- 403: 禁止访问
- 404: 资源不存在
- 500: 服务器内部错误

## 数据库表结构参考

### goods_category (商品分类表)
```sql
CREATE TABLE goods_category (
  category_id INT PRIMARY KEY AUTO_INCREMENT,
  category_name VARCHAR(100) NOT NULL,
  category_icon VARCHAR(255),
  parent_id INT DEFAULT 0,
  sort_order INT DEFAULT 0,
  is_show TINYINT DEFAULT 1,
  created_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
);
```

### goods_info (商品信息表)
```sql
CREATE TABLE goods_info (
  goods_id INT PRIMARY KEY AUTO_INCREMENT,
  goods_name VARCHAR(200) NOT NULL,
  goods_desc TEXT,
  goods_price DECIMAL(10,2) NOT NULL,
  goods_original_price DECIMAL(10,2),
  goods_image VARCHAR(500),
  category_id INT NOT NULL,
  user_id INT NOT NULL,
  goods_status TINYINT DEFAULT 1, -- 1-上架, 0-下架
  is_new TINYINT DEFAULT 0, -- 1-全新, 0-二手
  view_count INT DEFAULT 0,
  like_count INT DEFAULT 0,
  publish_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  created_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  updated_time DATETIME DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  FOREIGN KEY (category_id) REFERENCES goods_category(category_id)
);
```

### system_notice (系统公告表)
```sql
CREATE TABLE system_notice (
  notice_id INT PRIMARY KEY AUTO_INCREMENT,
  notice_title VARCHAR(200) NOT NULL,
  notice_content TEXT,
  notice_type TINYINT DEFAULT 1, -- 1-普通公告, 2-重要公告
  is_top TINYINT DEFAULT 0, -- 1-置顶
  is_show TINYINT DEFAULT 1, -- 1-显示
  publish_time DATETIME DEFAULT CURRENT_TIMESTAMP,
  expire_time DATETIME,
  created_time DATETIME DEFAULT CURRENT_TIMESTAMP
);
```

## 接口详情

### 1. 获取分类列表

**接口地址:** `GET /category/list`

**请求参数:**
| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| is_show | number | 否 | 是否显示(1-显示, 0-不显示)，默认1 |

**响应数据:**
```json
{
  "code": 200,
  "message": "success",
  "data": [
    {
      "category_id": 1,
      "category_name": "电子产品",
      "category_icon": "http://example.com/icon/electronics.png",
      "is_show": 1
    }
  ],
  "timestamp": "2024-01-15T10:30:00Z"
}
```

### 2. 获取推荐商品

**接口地址:** `GET /goods/recommend`

**请求参数:**
| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| goods_status | number | 否 | 商品状态(1-上架)，默认1 |
| sort_by | string | 否 | 排序字段(time/popularity)，默认time |
| sort_order | string | 否 | 排序顺序(asc/desc)，默认desc |
| page | number | 否 | 页码，默认1 |
| page_size | number | 否 | 每页数量，默认20 |

**响应数据:**
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "list": [
      {
        "goods_id": 1,
        "goods_name": "华为Mate60 Pro 智能手机",
        "goods_price": 6999.00,
        "goods_original_price": 7999.00,
        "goods_image": "http://example.com/images/goods1.jpg",
        "category_id": 1,
        "goods_status": 1,
        "is_new": 1,
        "publish_time": "2024-01-15T10:30:00Z",
        "view_count": 1520
      }
    ],
    "total": 100,
    "page": 1,
    "page_size": 20
  },
  "timestamp": "2024-01-15T10:30:00Z"
}
```

### 3. 获取置顶公告

**接口地址:** `GET /notice/top`

**请求参数:**
| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| is_top | number | 否 | 是否置顶(1-置顶)，默认1 |
| is_show | number | 否 | 是否显示(1-显示)，默认1 |

**响应数据:**
```json
{
  "code": 200,
  "message": "success",
  "data": [
    {
      "notice_id": 1,
      "notice_title": "平台维护通知",
      "notice_content": "系统将于今晚23:00-01:00进行维护",
      "is_top": 1,
      "is_show": 1,
      "publish_time": "2024-01-15T09:00:00Z"
    }
  ],
  "timestamp": "2024-01-15T10:30:00Z"
}
```

### 4. 搜索商品

**接口地址:** `GET /goods/search`

**请求参数:**
| 参数名 | 类型 | 必填 | 说明 |
|--------|------|------|------|
| keyword | string | 否 | 搜索关键词 |
| category_id | number | 否 | 分类ID |
| min_price | number | 否 | 最低价格 |
| max_price | number | 否 | 最高价格 |
| is_new | number | 否 | 新旧程度(1-全新, 2-二手) |
| sort_by | string | 否 | 排序字段(time/price/popularity)，默认time |
| sort_order | string | 否 | 排序顺序(asc/desc)，默认desc |
| page | number | 否 | 页码，默认1 |
| page_size | number | 否 | 每页数量，默认20 |

**响应数据:**
```json
{
  "code": 200,
  "message": "success",
  "data": {
    "list": [
      {
        "goods_id": 1,
        "goods_name": "搜索到的商品",
        "goods_price": 6999.00,
        "goods_image": "http://example.com/images/goods1.jpg",
        "category_id": 1,
        "goods_status": 1,
        "is_new": 1,
        "publish_time": "2024-01-15T10:30:00Z",
        "view_count": 1520
      }
    ],
    "total": 50,
    "page": 1,
    "page_size": 20,
    "has_more": true
  },
  "timestamp": "2024-01-15T10:30:00Z"
}
```

## 错误处理

### 通用错误响应
```json
{
  "code": 400,
  "message": "请求参数错误",
  "data": null,
  "timestamp": "2024-01-15T10:30:00Z"
}
```

### 具体错误场景
1. **参数验证失败**: 返回400状态码，message中说明具体错误信息
2. **资源不存在**: 返回404状态码
3. **服务器错误**: 返回500状态码，避免暴露敏感信息
4. **权限不足**: 返回403状态码

## 安全要求

1. **HTTPS**: 生产环境必须使用HTTPS
2. **参数验证**: 所有输入参数必须进行验证和过滤
3. **SQL注入防护**: 使用参数化查询或ORM
4. **XSS防护**: 对输出内容进行转义
5. **频率限制**: 对敏感接口实施请求频率限制
6. **身份验证**: 需要身份验证的接口使用JWT Token

## 性能优化建议

1. **数据库索引**: 对常用查询字段建立索引
2. **缓存策略**: 使用Redis缓存热点数据
3. **分页查询**: 所有列表接口必须支持分页
4. **图片优化**: 商品图片支持多种尺寸和格式
5. **CDN加速**: 静态资源使用CDN分发

## 部署要求

1. **环境变量**: 数据库连接等配置使用环境变量
2. **日志记录**: 记录请求日志和错误日志
3. **监控告警**: 设置系统监控和异常告警
4. **备份策略**: 定期备份数据库和重要文件

## 版本管理

建议在API路径中包含版本号，例如：`/api/v1/category/list`

## 接口测试

提供完整的接口测试用例，包括：
- 正常场景测试
- 边界值测试
- 异常场景测试
- 性能测试