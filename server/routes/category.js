const express = require('express');
const router = express.Router();
const Joi = require('joi');

// 参数验证schema
const listSchema = Joi.object({
  is_show: Joi.number().valid(0, 1).default(1)
});

// 模拟数据（实际项目中应该从数据库获取）
const mockCategories = [
  {
    category_id: 1,
    category_name: '电子产品',
    category_icon: 'http://example.com/icon/electronics.png',
    is_show: 1
  },
  {
    category_id: 2,
    category_name: '服装服饰',
    category_icon: 'http://example.com/icon/clothing.png',
    is_show: 1
  },
  {
    category_id: 3,
    category_name: '家居用品',
    category_icon: 'http://example.com/icon/home.png',
    is_show: 1
  },
  {
    category_id: 4,
    category_name: '图书文具',
    category_icon: 'http://example.com/icon/books.png',
    is_show: 1
  },
  {
    category_id: 5,
    category_name: '运动户外',
    category_icon: 'http://example.com/icon/sports.png',
    is_show: 1
  },
  {
    category_id: 6,
    category_name: '美妆个护',
    category_icon: 'http://example.com/icon/beauty.png',
    is_show: 1
  }
];

/**
 * GET /api/category/list
 * 获取分类列表
 */
router.get('/list', async (req, res) => {
  try {
    // 参数验证
    const { error, value } = listSchema.validate(req.query);
    if (error) {
      return res.status(400).json({
        code: 400,
        message: error.details[0].message,
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    const { is_show } = value;

    // 模拟数据库查询（实际项目中替换为真实数据库操作）
    let categories = mockCategories;
    
    if (is_show !== undefined) {
      categories = categories.filter(category => category.is_show === is_show);
    }

    res.json({
      code: 200,
      message: 'success',
      data: categories,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取分类列表错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

/**
 * GET /api/category/:id
 * 获取分类详情
 */
router.get('/:id', async (req, res) => {
  try {
    const categoryId = parseInt(req.params.id);
    
    if (isNaN(categoryId)) {
      return res.status(400).json({
        code: 400,
        message: '分类ID格式错误',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    // 模拟数据库查询
    const category = mockCategories.find(cat => cat.category_id === categoryId);
    
    if (!category) {
      return res.status(404).json({
        code: 404,
        message: '分类不存在',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    res.json({
      code: 200,
      message: 'success',
      data: category,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取分类详情错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

module.exports = router;