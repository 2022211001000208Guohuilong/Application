const express = require('express');
const router = express.Router();
const Joi = require('joi');

// 参数验证schema
const recommendSchema = Joi.object({
  goods_status: Joi.number().valid(0, 1).default(1),
  sort_by: Joi.string().valid('time', 'popularity').default('time'),
  sort_order: Joi.string().valid('asc', 'desc').default('desc'),
  page: Joi.number().min(1).default(1),
  page_size: Joi.number().min(1).max(100).default(20)
});

const searchSchema = Joi.object({
  keyword: Joi.string().max(100).allow(''),
  category_id: Joi.number().min(1),
  min_price: Joi.number().min(0),
  max_price: Joi.number().min(0),
  is_new: Joi.number().valid(1, 2),
  sort_by: Joi.string().valid('time', 'price', 'popularity').default('time'),
  sort_order: Joi.string().valid('asc', 'desc').default('desc'),
  page: Joi.number().min(1).default(1),
  page_size: Joi.number().min(1).max(100).default(20)
});

// 生成模拟商品数据
function generateMockGoods(count = 20, startIndex = 0, keyword = '', categoryId = null) {
  const goodsList = [];
  const categories = [1, 2, 3, 4, 5, 6];
  
  for (let i = 0; i < count; i++) {
    const globalIndex = startIndex + i;
    const isNew = Math.random() > 0.5 ? 1 : 0;
    const category = categoryId || categories[Math.floor(Math.random() * categories.length)];
    
    goodsList.push({
      goods_id: globalIndex + 1,
      goods_name: `${keyword || '商品'} ${globalIndex + 1}`,
      goods_price: Math.floor(Math.random() * 1000) + 100,
      goods_original_price: Math.random() > 0.7 ? Math.floor(Math.random() * 1500) + 200 : null,
      goods_image: `https://example.com/images/goods${(globalIndex % 10) + 1}.jpg`,
      category_id: category,
      goods_status: 1,
      is_new: isNew,
      publish_time: new Date(Date.now() - Math.random() * 30 * 24 * 60 * 60 * 1000).toISOString(),
      view_count: Math.floor(Math.random() * 5000)
    });
  }
  
  return goodsList;
}

// 排序商品列表
function sortGoods(goodsList, sortBy, sortOrder) {
  return goodsList.sort((a, b) => {
    let comparison = 0;
    
    switch (sortBy) {
      case 'price':
        comparison = a.goods_price - b.goods_price;
        break;
      case 'time':
        comparison = new Date(a.publish_time).getTime() - new Date(b.publish_time).getTime();
        break;
      case 'popularity':
        comparison = a.view_count - b.view_count;
        break;
    }
    
    return sortOrder === 'desc' ? -comparison : comparison;
  });
}

/**
 * GET /api/goods/recommend
 * 获取推荐商品
 */
router.get('/recommend', async (req, res) => {
  try {
    // 参数验证
    const { error, value } = recommendSchema.validate(req.query);
    if (error) {
      return res.status(400).json({
        code: 400,
        message: error.details[0].message,
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    const { goods_status, sort_by, sort_order, page, page_size } = value;
    const startIndex = (page - 1) * page_size;

    // 模拟数据库查询
    let goodsList = generateMockGoods(page_size, startIndex);
    
    // 应用筛选条件
    goodsList = goodsList.filter(goods => goods.goods_status === goods_status);
    
    // 排序
    goodsList = sortGoods(goodsList, sort_by, sort_order);

    res.json({
      code: 200,
      message: 'success',
      data: {
        list: goodsList,
        total: 100, // 模拟总数
        page,
        page_size
      },
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取推荐商品错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

/**
 * GET /api/goods/search
 * 搜索商品
 */
router.get('/search', async (req, res) => {
  try {
    // 参数验证
    const { error, value } = searchSchema.validate(req.query);
    if (error) {
      return res.status(400).json({
        code: 400,
        message: error.details[0].message,
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    const { 
      keyword, 
      category_id, 
      min_price, 
      max_price, 
      is_new, 
      sort_by, 
      sort_order, 
      page, 
      page_size 
    } = value;
    
    const startIndex = (page - 1) * page_size;

    // 模拟数据库查询
    let goodsList = generateMockGoods(page_size * 2, startIndex, keyword, category_id);
    
    // 应用搜索条件
    if (keyword) {
      goodsList = goodsList.filter(goods => 
        goods.goods_name.toLowerCase().includes(keyword.toLowerCase())
      );
    }
    
    if (category_id) {
      goodsList = goodsList.filter(goods => goods.category_id === category_id);
    }
    
    if (min_price !== undefined) {
      goodsList = goodsList.filter(goods => goods.goods_price >= min_price);
    }
    
    if (max_price !== undefined) {
      goodsList = goodsList.filter(goods => goods.goods_price <= max_price);
    }
    
    if (is_new !== undefined) {
      goodsList = goodsList.filter(goods => 
        is_new === 0 ? true : goods.is_new === (is_new === 1 ? 1 : 0)
      );
    }
    
    // 排序
    goodsList = sortGoods(goodsList, sort_by, sort_order);
    
    // 分页
    const paginatedList = goodsList.slice(0, page_size);
    const total = goodsList.length;
    const hasMore = startIndex + page_size < total;

    res.json({
      code: 200,
      message: 'success',
      data: {
        list: paginatedList,
        total,
        page,
        page_size,
        has_more: hasMore
      },
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('搜索商品错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

/**
 * GET /api/goods/:id
 * 获取商品详情
 */
router.get('/:id', async (req, res) => {
  try {
    const goodsId = parseInt(req.params.id);
    
    if (isNaN(goodsId)) {
      return res.status(400).json({
        code: 400,
        message: '商品ID格式错误',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    // 模拟数据库查询
    const mockGoods = generateMockGoods(1, goodsId - 1);
    const goods = mockGoods[0];
    
    if (!goods) {
      return res.status(404).json({
        code: 404,
        message: '商品不存在',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    res.json({
      code: 200,
      message: 'success',
      data: goods,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取商品详情错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

module.exports = router;