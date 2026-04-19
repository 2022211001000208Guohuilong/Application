/*
 Navicat Premium Data Transfer

 Source Server         : ghl
 Source Server Type    : MySQL
 Source Server Version : 80037 (8.0.37)
 Source Host           : localhost:3306
 Source Schema         : neighbor_exchange_platform

 Target Server Type    : MySQL
 Target Server Version : 80037 (8.0.37)
 File Encoding         : 65001

 Date: 13/04/2026 15:25:14
*/

SET NAMES utf8mb4;
SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- Table structure for admin_base
-- ----------------------------
DROP TABLE IF EXISTS `admin_base`;
CREATE TABLE `admin_base`  (
  `id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '管理员ID',
  `username` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '管理员账号',
  `password` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '加密后的登录密码（建议存 bcrypt 等哈希）',
  `role` tinyint UNSIGNED NOT NULL DEFAULT 1 COMMENT '角色：1-普通管理员，2-超级管理员',
  `avatar` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL,
  `created_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  `updated_time` datetime NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`id`) USING BTREE,
  UNIQUE INDEX `uk_admin_username`(`username` ASC) USING BTREE,
  INDEX `idx_admin_role`(`role` ASC) USING BTREE
) ENGINE = InnoDB AUTO_INCREMENT = 4 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '后台管理员表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for chat_record
-- ----------------------------
DROP TABLE IF EXISTS `chat_record`;
CREATE TABLE `chat_record`  (
  `chat_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '聊天记录ID（主键）',
  `goods_id` bigint NOT NULL COMMENT '相关商品',
  `from_user_id` bigint UNSIGNED NOT NULL COMMENT '发送人ID（外键）',
  `to_user_id` bigint UNSIGNED NOT NULL COMMENT '接收人ID（外键）',
  `chat_content` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '聊天内容',
  `chat_type` tinyint NOT NULL DEFAULT 1 COMMENT '消息类型：1-文字，2-图片',
  `is_read` tinyint NOT NULL DEFAULT 0 COMMENT '已读状态：0-未读，1-已读',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发送时间',
  PRIMARY KEY (`chat_id`) USING BTREE,
  INDEX `idx_from_user_id`(`from_user_id` ASC) USING BTREE,
  INDEX `idx_to_user_id`(`to_user_id` ASC) USING BTREE,
  INDEX `idx_create_time`(`create_time` ASC) USING BTREE,
  CONSTRAINT `chat_record_ibfk_1` FOREIGN KEY (`from_user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `chat_record_ibfk_2` FOREIGN KEY (`to_user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 226 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '聊天记录表（适配消息聊天页）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for goods_audit
-- ----------------------------
DROP TABLE IF EXISTS `goods_audit`;
CREATE TABLE `goods_audit`  (
  `audit_id` bigint NOT NULL AUTO_INCREMENT COMMENT '审核记录ID（自增主键）',
  `goods_id` bigint UNSIGNED NOT NULL COMMENT '关联闲置物品ID',
  `audit_status` tinyint NOT NULL DEFAULT 1 COMMENT '审核状态：1-待审核，2-审核通过，3-审核驳回',
  `audit_admin_id` bigint NULL DEFAULT NULL COMMENT '审核人ID（关联后台管理员表）',
  `audit_time` datetime NULL DEFAULT NULL COMMENT '审核完成时间',
  `reject_reason` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '驳回原因（审核驳回时必填）',
  `audit_note` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '管理员内部备注（不展示给用户）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '审核记录创建时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '审核记录更新时间',
  PRIMARY KEY (`audit_id`) USING BTREE,
  INDEX `idx_goods_id`(`goods_id` ASC) USING BTREE COMMENT '关联物品索引',
  INDEX `idx_audit_status`(`audit_status` ASC) USING BTREE COMMENT '审核状态索引',
  INDEX `idx_audit_admin_id`(`audit_admin_id` ASC) USING BTREE COMMENT '审核人索引',
  CONSTRAINT `fk_audit_goods` FOREIGN KEY (`goods_id`) REFERENCES `goods_info` (`goods_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 23 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '闲置物品后台审核表' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for goods_category
-- ----------------------------
DROP TABLE IF EXISTS `goods_category`;
CREATE TABLE `goods_category`  (
  `cate_id` int UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '分类ID（主键）',
  `parent_cate_id` int UNSIGNED NOT NULL DEFAULT 0 COMMENT '父分类ID（顶级分类=0）',
  `cate_name` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '分类名称（如“数码/书籍”）',
  `cate_icon` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '分类图标URL（首页展示）',
  `is_show` tinyint NOT NULL DEFAULT 1 COMMENT '展示状态：0-隐藏，1-显示',
  PRIMARY KEY (`cate_id`) USING BTREE,
  INDEX `idx_parent_cate_id`(`parent_cate_id` ASC) USING BTREE,
  INDEX `idx_is_show`(`is_show` ASC) USING BTREE
) ENGINE = InnoDB AUTO_INCREMENT = 12 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '闲置物品分类表（适配首页/发布页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for goods_collect
-- ----------------------------
DROP TABLE IF EXISTS `goods_collect`;
CREATE TABLE `goods_collect`  (
  `collect_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '收藏记录ID（主键）',
  `user_id` bigint UNSIGNED NOT NULL COMMENT '收藏用户ID（外键）',
  `goods_id` bigint UNSIGNED NOT NULL COMMENT '被收藏物品ID（外键）',
  `collect_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '收藏时间',
  PRIMARY KEY (`collect_id`) USING BTREE,
  UNIQUE INDEX `uk_user_goods`(`user_id` ASC, `goods_id` ASC) USING BTREE COMMENT '避免重复收藏',
  INDEX `goods_id`(`goods_id` ASC) USING BTREE,
  CONSTRAINT `goods_collect_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `goods_collect_ibfk_2` FOREIGN KEY (`goods_id`) REFERENCES `goods_info` (`goods_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 38 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '物品收藏表（适配“我的-我的收藏”页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for goods_info
-- ----------------------------
DROP TABLE IF EXISTS `goods_info`;
CREATE TABLE `goods_info`  (
  `goods_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '物品ID（主键）',
  `user_id` bigint UNSIGNED NOT NULL COMMENT '发布者ID（外键）',
  `cate_id` int UNSIGNED NOT NULL COMMENT '物品分类ID（外键）',
  `goods_name` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '物品名称',
  `goods_desc` text CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '物品描述（发布页填写）',
  `goods_pic` text CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL COMMENT '物品图片URL（逗号分隔多图）',
  `goods_new_level` tinyint NOT NULL COMMENT '新旧程度：1-全新，2-99新，3-95新，4-9成新，5-8成新，6-7成及以下',
  `goods_type` tinyint NOT NULL COMMENT '流转类型：1-只换，2-只卖，3-可换可卖',
  `goods_price` decimal(10, 2) NULL DEFAULT 0.00 COMMENT '售卖价格（只换=0）',
  `exchange_want` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '期望交换的物品（发布页填写）',
  `goods_lng` decimal(10, 6) NOT NULL COMMENT '物品定位经度（附近页面核心）',
  `goods_lat` decimal(10, 6) NOT NULL COMMENT '物品定位纬度（附近页面核心）',
  `goods_status` tinyint NOT NULL DEFAULT 3 COMMENT '物品状态：0- 下架 1-上架，2-已成交，3-审核中，4-已取消，5-审核不通过',
  `browse_count` int UNSIGNED NOT NULL DEFAULT 0 COMMENT '物品浏览量（多端同步）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发布时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '更新时间',
  PRIMARY KEY (`goods_id`) USING BTREE,
  INDEX `idx_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_cate_id`(`cate_id` ASC) USING BTREE,
  INDEX `idx_goods_status`(`goods_status` ASC) USING BTREE,
  INDEX `idx_goods_lng_lat`(`goods_lng` ASC, `goods_lat` ASC) USING BTREE COMMENT '经纬度联合索引（优化附近页面查询）',
  CONSTRAINT `goods_info_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `goods_info_ibfk_2` FOREIGN KEY (`cate_id`) REFERENCES `goods_category` (`cate_id`) ON DELETE RESTRICT ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 37 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '闲置物品表（适配首页/附近/发布页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for goods_trade
-- ----------------------------
DROP TABLE IF EXISTS `goods_trade`;
CREATE TABLE `goods_trade`  (
  `trade_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '2',
  `from_user_id` bigint UNSIGNED NOT NULL COMMENT '申请人ID（买家/交换方，外键）',
  `to_user_id` bigint UNSIGNED NOT NULL COMMENT '物主ID（卖家/被交换方，外键）',
  `goods_id` bigint UNSIGNED NOT NULL COMMENT '目标物品ID（外键）',
  `trade_type` tinyint NOT NULL COMMENT '交易类型：1-购买，2-交换',
  `exchange_type` tinyint NULL DEFAULT NULL COMMENT '交换类型： 1-当面交换，2-邮寄交换',
  `addr_id` bigint NULL DEFAULT NULL COMMENT '邮寄地址',
  `apply_price` decimal(10, 2) NULL DEFAULT 0.00 COMMENT '报价/协商价格',
  `apply_item` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '交换物品',
  `apply_desc` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '申请备注',
  `trade_status` tinyint NOT NULL DEFAULT 1 COMMENT '交易状态：1-待处理，2-已同意，3-已拒绝，4-已完成， 5-已取消  6-已售罄',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '申请时间',
  `handle_time` datetime NULL DEFAULT NULL COMMENT '处理时间',
  PRIMARY KEY (`trade_id`) USING BTREE,
  INDEX `idx_from_user_id`(`from_user_id` ASC) USING BTREE,
  INDEX `idx_to_user_id`(`to_user_id` ASC) USING BTREE,
  INDEX `idx_trade_status`(`trade_status` ASC) USING BTREE,
  INDEX `goods_id`(`goods_id` ASC) USING BTREE,
  CONSTRAINT `goods_trade_ibfk_1` FOREIGN KEY (`from_user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `goods_trade_ibfk_2` FOREIGN KEY (`to_user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE,
  CONSTRAINT `goods_trade_ibfk_3` FOREIGN KEY (`goods_id`) REFERENCES `goods_info` (`goods_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 17 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '交易申请表（适配“我的-我的交易”页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for system_notice
-- ----------------------------
DROP TABLE IF EXISTS `system_notice`;
CREATE TABLE `system_notice`  (
  `notice_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '公告ID（主键）',
  `notice_title` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '公告标题（首页展示）',
  `notice_content` text CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '公告内容',
  `is_top` tinyint NOT NULL DEFAULT 0 COMMENT '置顶状态：0-否，1-是',
  `is_show` tinyint NOT NULL DEFAULT 1 COMMENT '展示状态：0-隐藏，1-显示',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发布时间',
  PRIMARY KEY (`notice_id`) USING BTREE,
  INDEX `idx_is_top`(`is_top` ASC) USING BTREE,
  INDEX `idx_is_show`(`is_show` ASC) USING BTREE
) ENGINE = InnoDB AUTO_INCREMENT = 8 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '系统公告表（适配首页公告栏）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for user_address
-- ----------------------------
DROP TABLE IF EXISTS `user_address`;
CREATE TABLE `user_address`  (
  `addr_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '地址ID（主键）',
  `user_id` bigint UNSIGNED NOT NULL COMMENT '关联用户ID（外键）',
  `addr_name` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '收货人姓名',
  `addr_phone` varchar(11) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '收货人电话',
  `addr_detail` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '详细地址',
  `is_default` tinyint NOT NULL DEFAULT 0 COMMENT '默认地址：0-否，1-是',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '创建时间',
  PRIMARY KEY (`addr_id`) USING BTREE,
  INDEX `idx_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_is_default`(`is_default` ASC) USING BTREE,
  CONSTRAINT `user_address_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 11 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '地址管理表（适配“我的-地址管理”页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for user_base
-- ----------------------------
DROP TABLE IF EXISTS `user_base`;
CREATE TABLE `user_base`  (
  `user_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '唯一用户ID（主键）',
  `user_account` varchar(50) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '登录账号（手机号/邮箱，唯一）',
  `user_pwd` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '加密后的登录密码（SHA256/MD5）',
  `user_nickname` varchar(30) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '用户昵称（多端展示）',
  `user_avatar` varchar(8192) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '用户头像URL',
  `introduction` varchar(255) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NULL DEFAULT NULL COMMENT '用户简介',
  `user_lng` decimal(10, 6) UNSIGNED ZEROFILL NULL DEFAULT 0000.000000 COMMENT '用户定位经度（默认值）',
  `user_lat` decimal(10, 6) UNSIGNED ZEROFILL NULL DEFAULT 0000.000000 COMMENT '用户定位纬度（默认值）',
  `user_status` tinyint(3) UNSIGNED ZEROFILL NOT NULL COMMENT '账号状态：0-正常，1-禁用',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '注册时间',
  `update_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP COMMENT '信息更新时间',
  PRIMARY KEY (`user_id`) USING BTREE,
  UNIQUE INDEX `uk_user_account`(`user_account` ASC) USING BTREE,
  INDEX `idx_user_status`(`user_status` ASC) USING BTREE
) ENGINE = InnoDB AUTO_INCREMENT = 17 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '用户基础信息表（适配“我的”页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for user_message
-- ----------------------------
DROP TABLE IF EXISTS `user_message`;
CREATE TABLE `user_message`  (
  `msg_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '消息ID（主键）',
  `user_id` bigint UNSIGNED NOT NULL COMMENT '接收人ID（外键）',
  `msg_type` tinyint NOT NULL COMMENT '消息类型：1-系统通知，2-交易通知',
  `msg_content` varchar(500) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '消息内容',
  `related_id` bigint UNSIGNED NULL DEFAULT NULL COMMENT '关联业务ID（trade_id/goods_id）',
  `is_read` tinyint NOT NULL DEFAULT 0 COMMENT '已读状态：0-未读，1-已读（消息页红点）',
  `create_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '发送时间',
  PRIMARY KEY (`msg_id`) USING BTREE,
  INDEX `idx_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_msg_type`(`msg_type` ASC) USING BTREE,
  INDEX `idx_is_read`(`is_read` ASC) USING BTREE,
  CONSTRAINT `user_message_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 22 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '消息表（适配“消息”页面）' ROW_FORMAT = Dynamic;

-- ----------------------------
-- Table structure for user_terminal_bind
-- ----------------------------
DROP TABLE IF EXISTS `user_terminal_bind`;
CREATE TABLE `user_terminal_bind`  (
  `bind_id` bigint UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '绑定记录ID（主键）',
  `user_id` bigint UNSIGNED NOT NULL COMMENT '关联用户ID（外键）',
  `terminal_type` tinyint NOT NULL COMMENT '终端类型：1-微信小程序，2-鸿蒙应用',
  `terminal_openid` varchar(100) CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci NOT NULL COMMENT '各端唯一标识（openid/设备ID）',
  `is_bind` tinyint NOT NULL DEFAULT 1 COMMENT '绑定状态：0-解绑，1-绑定',
  `bind_time` datetime NOT NULL DEFAULT CURRENT_TIMESTAMP COMMENT '绑定时间',
  PRIMARY KEY (`bind_id`) USING BTREE,
  UNIQUE INDEX `uk_terminal_openid`(`terminal_openid` ASC) USING BTREE,
  INDEX `idx_user_id`(`user_id` ASC) USING BTREE,
  INDEX `idx_terminal_type`(`terminal_type` ASC) USING BTREE,
  CONSTRAINT `user_terminal_bind_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `user_base` (`user_id`) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB AUTO_INCREMENT = 5 CHARACTER SET = utf8mb4 COLLATE = utf8mb4_0900_ai_ci COMMENT = '用户多端绑定表（适配多端登录）' ROW_FORMAT = Dynamic;

SET FOREIGN_KEY_CHECKS = 1;
