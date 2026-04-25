# Piwenjianchuli (批量文件处理)

一个基于 Ruby 开发的强大批量文件重命名工具，采用 Thor 构建命令行界面，支持多种重命名模式，内置 dry-run 预览机制与冲突检测功能。

## 功能特性

- **跨平台路径处理**: 使用 Pathname 实现跨平台兼容
- **多种重命名模式**:
  - 正则表达式替换
  - 序号填充（前缀/后缀）
  - 大小写转换（小写、大写、标题、驼峰）
  - 日期前缀/后缀
  - 文本替换
  - 修剪空白和特殊字符
- **安全机制**:
  - Dry-run 预览模式，操作前查看效果
  - 冲突检测，避免重命名冲突
- **灵活筛选**:
  - 递归处理子目录
  - 按模式包含/排除文件
  - 多种排序方式

## 安装

确保你的系统已安装 Ruby 2.7+，然后执行：

```bash
bundle install
```

或者作为 gem 安装：

```bash
gem build piwenjianchuli.gemspec
gem install piwenjianchuli-0.1.0.gem
```

## 使用方法

### 基本语法

```bash
piwenjianchuli [全局选项] 命令 [命令选项] 文件...
```

### 全局选项

| 选项 | 短选项 | 描述 |
|------|--------|------|
| `--dry-run` | `-n` | 预览模式，不实际修改文件 |
| `--verbose` | `-V` | 详细输出 |
| `--recursive` | `-r` | 递归处理子目录 |
| `--include PATTERN` | `-i` | 仅包含匹配模式的文件 |
| `--exclude PATTERN` | `-e` | 排除匹配模式的文件 |
| `--sort ORDER` | `-s` | 排序方式: name, name_desc, time, time_desc, size, size_desc |

### 命令详解

#### 1. 正则表达式替换 (regex)

使用正则表达式重命名文件。

```bash
# 将 "IMG_xxx.jpg" 替换为 "photo_xxx.jpg"
piwenjianchuli regex "IMG_" "photo_" *.jpg

# 大小写不敏感匹配
piwenjianchuli regex -I "img" "photo" *.jpg

# 使用捕获组
piwenjianchuli regex "(IMG)_(\d+)" '\2_\1' *.jpg
```

#### 2. 序号填充 (sequence)

为文件添加序号前缀或后缀。

```bash
# 添加 3 位序号前缀 (001_, 002_, ...)
piwenjianchuli sequence -S 1 -P 3 -p prefix *.jpg

# 添加序号后缀
piwenjianchuli sequence -p suffix -s "_" *.jpg

# 完全替换为序号
piwenjianchuli sequence -p replace *.png
```

选项:
- `-S, --start NUM`: 起始序号 (默认: 1)
- `-P, --padding NUM`: 填充位数 (默认: 3)
- `-p, --position MODE`: 位置: prefix (前缀), suffix (后缀), replace (替换)
- `-s, --separator STR`: 分隔符 (默认: "_")

#### 3. 大小写转换 (case)

转换文件名大小写。

```bash
# 转换为小写
piwenjianchuli case lower *.txt

# 转换为大写
piwenjianchuli case upper *.txt

# 转换为标题格式 (Test_File.txt)
piwenjianchuli case title *.txt

# 转换为驼峰格式 (testFile.txt)
piwenjianchuli case camel *.txt
```

模式选项: `lower`, `upper`, `title`, `camel`

#### 4. 日期前缀 (date)

基于文件日期重命名。

```bash
# 使用修改日期作为前缀
piwenjianchuli date -f "%Y%m%d" *.jpg

# 自定义格式和位置
piwenjianchuli date -f "%Y-%m-%d" -p suffix -s "-" *.txt

# 使用创建时间
piwenjianchuli date -t ctime *.png
```

选项:
- `-f, --format STR`: 日期格式 (strftime 风格，默认: "%Y%m%d")
- `-p, --position MODE`: 位置: prefix, suffix, replace
- `-s, --separator STR`: 分隔符 (默认: "_")
- `-t, --time_source MODE`: 时间源: mtime (修改时间), ctime (创建时间), atime (访问时间)

#### 5. 文本替换 (replace)

简单文本替换（非正则）。

```bash
# 简单文本替换
piwenjianchuli replace "old" "new" *.txt

# 大小写不敏感
piwenjianchuli replace -I "OLD" "new" *.txt
```

#### 6. 修剪 (trim)

修剪文件名中的空白和特殊字符。

```bash
# 修剪两端的空格和下划线
piwenjianchuli trim -m both -c " _" *.txt

# 仅修剪开头
piwenjianchuli trim -m leading *.txt

# 仅修剪结尾
piwenjianchuli trim -m trailing *.txt
```

### 使用场景示例

#### 音视频整理

```bash
# 将 "video (1).mp4" 等重命名为有序格式
piwenjianchuli regex "\s*\(\d+\)" "" *.mp4
piwenjianchuli sequence -p prefix *.mp4

# 按录制日期整理视频
piwenjianchuli date -f "%Y%m%d" -p prefix *.mp4
```

#### 照片归档

```bash
# 将相机照片重命名为统一格式
piwenjianchuli regex "IMG_|DSC_" "photo_" *.jpg

# 按拍摄日期组织
piwenjianchuli -r -i "*.jpg" date -f "%Y-%m-%d" ./photos

# 添加序号
piwenjianchuli -s time_desc sequence -p prefix *.jpg
```

#### 日志规范化

```bash
# 转换为小写
piwenjianchuli case lower *.log

# 统一日期格式
piwenjianchuli regex "(\d{4})-(\d{2})-(\d{2})" '\1\2\3' *.log

# 清理多余空格
piwenjianchuli trim -c " " *.log
```

### 安全提示

1. **始终先使用 `--dry-run` 预览**:
   ```bash
   piwenjianchuli -n regex "old" "new" *.txt
   ```

2. **在重要文件上操作前备份**:
   ```bash
   cp -r important_files important_files_backup
   ```

3. **使用 `--verbose` 查看详细信息**:
   ```bash
   piwenjianchuli -V sequence *.jpg
   ```

## 测试

运行测试套件：

```bash
bundle exec rspec
```

## 项目结构

```
piwenjianchuli/
├── exe/
│   └── piwenjianchuli          # 可执行文件
├── lib/
│   ├── piwenjianchuli/
│   │   ├── cli.rb              # Thor 命令行界面
│   │   ├── renamer.rb          # 核心重命名逻辑
│   │   ├── strategies.rb       # 重命名策略
│   │   └── version.rb          # 版本信息
│   └── piwenjianchuli.rb       # 主入口
├── spec/                        # RSpec 测试
├── Gemfile                      # 依赖管理
├── Rakefile                     # 构建任务
└── piwenjianchuli.gemspec      # Gem 规格
```

## 开发

1. Fork 项目
2. 创建功能分支 (`git checkout -b my-new-feature`)
3. 提交更改 (`git commit -am 'Add some feature'`)
4. 推送到分支 (`git push origin my-new-feature`)
5. 创建 Pull Request

## 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件