const express = require('express');
const router = express.Router();
const Joi = require('joi');

// 参数验证schema
const topSchema = Joi.object({
  is_top: Joi.number().valid(0, 1).default(1),
  is_show: Joi.number().valid(0, 1).default(1)
});

const listSchema = Joi.object({
  page: Joi.number().min(1).default(1),
  page_size: Joi.number().min(1).max(100).default(20),
  notice_type: Joi.number().valid(1, 2)
});

// 模拟数据
const mockNotices = [
  {
    notice_id: 1,
    notice_title: '平台维护通知',
    notice_content: '为了提供更好的服务体验，系统将于今晚23:00-01:00进行维护升级，期间可能无法正常访问，敬请谅解。',
    notice_type: 1,
    is_top: 1,
    is_show: 1,
    publish_time: '2024-01-15T09:00:00Z',
    expire_time: '2024-01-16T01:00:00Z'
  },
  {
    notice_id: 2,
    notice_title: '新春活动开启',
    notice_content: '新春佳节将至，平台推出多项优惠活动，欢迎参与！活动时间：2024年1月20日-2月20日。',
    notice_type: 2,
    is_top: 1,
    is_show: 1,
    publish_time: '2024-01-10T14:30:00Z',
    expire_time: '2024-02-20T23:59:59Z'
  },
  {
    notice_id: 3,
    notice_title: '用户协议更新',
    notice_content: '我们更新了用户协议和隐私政策，请仔细阅读。',
    notice_type: 1,
    is_top: 0,
    is_show: 1,
    publish_time: '2024-01-05T10:00:00Z',
    expire_time: null
  }
];

/**
 * GET /api/notice/top
 * 获取置顶公告
 */
router.get('/top', async (req, res) => {
  try {
    // 参数验证
    const { error, value } = topSchema.validate(req.query);
    if (error) {
      return res.status(400).json({
        code: 400,
        message: error.details[0].message,
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    const { is_top, is_show } = value;

    // 模拟数据库查询
    let notices = mockNotices;
    
    // 应用筛选条件
    if (is_top !== undefined) {
      notices = notices.filter(notice => notice.is_top === is_top);
    }
    
    if (is_show !== undefined) {
      notices = notices.filter(notice => notice.is_show === is_show);
    }
    
    // 过滤过期公告
    const now = new Date();
    notices = notices.filter(notice => 
      !notice.expire_time || new Date(notice.expire_time) > now
    );

    res.json({
      code: 200,
      message: 'success',
      data: notices,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取置顶公告错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

/**
 * GET /api/notice/list
 * 获取公告列表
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

    const { page, page_size, notice_type } = value;
    const startIndex = (page - 1) * page_size;

    // 模拟数据库查询
    let notices = [...mockNotices];
    
    // 应用筛选条件
    if (notice_type !== undefined) {
      notices = notices.filter(notice => notice.notice_type === notice_type);
    }
    
    // 过滤过期公告
    const now = new Date();
    notices = notices.filter(notice => 
      !notice.expire_time || new Date(notice.expire_time) > now
    );
    
    // 排序（按发布时间降序）
    notices.sort((a, b) => new Date(b.publish_time).getTime() - new Date(a.publish_time).getTime());
    
    // 分页
    const paginatedNotices = notices.slice(startIndex, startIndex + page_size);

    res.json({
      code: 200,
      message: 'success',
      data: {
        list: paginatedNotices,
        total: notices.length,
        page,
        page_size
      },
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取公告列表错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

/**
 * GET /api/notice/:id
 * 获取公告详情
 */
router.get('/:id', async (req, res) => {
  try {
    const noticeId = parseInt(req.params.id);
    
    if (isNaN(noticeId)) {
      return res.status(400).json({
        code: 400,
        message: '公告ID格式错误',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    // 模拟数据库查询
    const notice = mockNotices.find(n => n.notice_id === noticeId);
    
    if (!notice) {
      return res.status(404).json({
        code: 404,
        message: '公告不存在',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    // 检查是否过期
    const now = new Date();
    if (notice.expire_time && new Date(notice.expire_time) <= now) {
      return res.status(404).json({
        code: 404,
        message: '公告已过期',
        data: null,
        timestamp: new Date().toISOString()
      });
    }

    res.json({
      code: 200,
      message: 'success',
      data: notice,
      timestamp: new Date().toISOString()
    });

  } catch (error) {
    console.error('获取公告详情错误:', error);
    res.status(500).json({
      code: 500,
      message: '服务器内部错误',
      data: null,
      timestamp: new Date().toISOString()
    });
  }
});

module.exports = router;