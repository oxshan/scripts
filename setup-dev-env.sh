#!/bin/bash

# ============================================
# 开发环境安装脚本
# 支持安装: Maven 3.8.1, JDK 8/17/25
# ============================================

set -e

# 颜色定义
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# 安装目录
DEV_DIR="/Users/ysy/dev"
SHELL_RC="$HOME/.zshrc"

# 下载地址
MAVEN_URL="https://archive.apache.org/dist/maven/maven-3/3.8.1/binaries/apache-maven-3.8.1-bin.tar.gz"
JDK8_URL="https://d10.injdk.cn/openjdk/oraclejdk/8/jdk-8u421-macosx-aarch64.tar.gz"
JDK17_URL="https://d10.injdk.cn/openjdk/oraclejdk/17/jdk-17_macos-aarch64_bin.tar.gz"
JDK25_URL="https://d10.injdk.cn/openjdk/oraclejdk/25/jdk-25_macos-aarch64_bin.tar.gz"
SETTINGS_XML_URL="https://raw.githubusercontent.com/oxshan/scripts/refs/heads/master/settings.xml"

# 安装路径
MAVEN_DIR="$DEV_DIR/apache-maven-3.8.1"
JDK8_DIR="$DEV_DIR/jdk8"
JDK17_DIR="$DEV_DIR/jdk17"
JDK25_DIR="$DEV_DIR/jdk25"

# 选择的组件
INSTALL_MAVEN=false
INSTALL_JDK8=false
INSTALL_JDK17=false
INSTALL_JDK25=false

# ============================================
# 工具函数
# ============================================

print_header() {
    echo -e "\n${BLUE}========================================${NC}"
    echo -e "${BLUE}  $1${NC}"
    echo -e "${BLUE}========================================${NC}\n"
}

print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_info() {
    echo -e "${BLUE}→ $1${NC}"
}

check_exists() {
    local dir=$1
    local name=$2
    if [ -d "$dir" ]; then
        print_warning "$name 已存在: $dir，跳过安装"
        return 0
    fi
    return 1
}

ensure_dir() {
    if [ ! -d "$1" ]; then
        mkdir -p "$1"
    fi
}

# ============================================
# 下载解压函数
# ============================================

download_and_extract() {
    local url=$1
    local target_dir=$2
    local name=$3
    local temp_file="/tmp/$(basename $url)"
    
    print_info "正在下载 $name..."
    curl -L -o "$temp_file" "$url" --progress-bar
    
    print_info "正在解压 $name..."
    ensure_dir "$target_dir"
    
    # 解压到临时目录
    local temp_extract="/tmp/extract_$$"
    mkdir -p "$temp_extract"
    tar -xzf "$temp_file" -C "$temp_extract"
    
    # 移动解压后的内容到目标目录
    local extracted_dir=$(ls "$temp_extract")
    if [ -d "$temp_extract/$extracted_dir" ]; then
        cp -R "$temp_extract/$extracted_dir"/* "$target_dir/" 2>/dev/null || true
        cp -R "$temp_extract/$extracted_dir"/.[!.]* "$target_dir/" 2>/dev/null || true
    fi
    
    # 清理
    rm -rf "$temp_file" "$temp_extract"
    
    print_success "$name 安装完成: $target_dir"
}

# ============================================
# 安装函数
# ============================================

install_maven() {
    if check_exists "$MAVEN_DIR" "Maven 3.8.1"; then
        return
    fi
    download_and_extract "$MAVEN_URL" "$MAVEN_DIR" "Maven 3.8.1"
    
    # 备份原 settings.xml
    if [ -f "$MAVEN_DIR/conf/settings.xml" ]; then
        cp "$MAVEN_DIR/conf/settings.xml" "$MAVEN_DIR/conf/settings.xml.bak"
        print_info "已备份原 settings.xml"
    fi
    
    # 下载并替换 settings.xml
    print_info "正在下载 settings.xml..."
    if curl -L -o "$MAVEN_DIR/conf/settings.xml" "$SETTINGS_XML_URL" --progress-bar --fail; then
        print_success "settings.xml 配置完成"
    else
        print_warning "settings.xml 下载失败，请手动下载并替换"
        print_warning "下载地址: $SETTINGS_XML_URL"
        print_warning "目标路径: $MAVEN_DIR/conf/settings.xml"
    fi
}

install_jdk8() {
    if check_exists "$JDK8_DIR" "JDK 8"; then
        return
    fi
    download_and_extract "$JDK8_URL" "$JDK8_DIR" "JDK 8"
}

install_jdk17() {
    if check_exists "$JDK17_DIR" "JDK 17"; then
        return
    fi
    download_and_extract "$JDK17_URL" "$JDK17_DIR" "JDK 17"
}

install_jdk25() {
    if check_exists "$JDK25_DIR" "JDK 25"; then
        return
    fi
    download_and_extract "$JDK25_URL" "$JDK25_DIR" "JDK 25"
}

# ============================================
# 环境变量配置
# ============================================

configure_env() {
    print_header "配置环境变量"
    
    # 备份原配置
    if [ -f "$SHELL_RC" ]; then
        cp "$SHELL_RC" "$SHELL_RC.backup.$(date +%Y%m%d%H%M%S)"
        print_info "已备份原配置文件"
    fi
    
    # 检查是否已配置过，移除旧配置
    if grep -q "# >>> dev-env-setup >>>" "$SHELL_RC" 2>/dev/null; then
        print_warning "检测到已有配置，将先移除旧配置"
        sed -i '' '/# >>> dev-env-setup >>>/,/# <<< dev-env-setup <<</d' "$SHELL_RC"
    fi
    
    # 添加新配置 - 开始标记
    echo "" >> "$SHELL_RC"
    echo "# >>> dev-env-setup >>>" >> "$SHELL_RC"
    echo "# 开发环境配置 - 由 setup-dev-env.sh 生成" >> "$SHELL_RC"
    echo "" >> "$SHELL_RC"

    # Maven 配置
    if [ "$INSTALL_MAVEN" = true ] || [ -d "$MAVEN_DIR" ]; then
        echo "# Maven" >> "$SHELL_RC"
        echo "export MAVEN_HOME=\"$MAVEN_DIR\"" >> "$SHELL_RC"
        echo 'export PATH="$MAVEN_HOME/bin:$PATH"' >> "$SHELL_RC"
        echo "" >> "$SHELL_RC"
    fi
    
    # JDK 配置 - 默认 JDK 8
    local default_jdk=""
    if [ "$INSTALL_JDK8" = true ] || [ -d "$JDK8_DIR" ]; then
        default_jdk="$JDK8_DIR"
    elif [ "$INSTALL_JDK17" = true ] || [ -d "$JDK17_DIR" ]; then
        default_jdk="$JDK17_DIR"
    elif [ "$INSTALL_JDK25" = true ] || [ -d "$JDK25_DIR" ]; then
        default_jdk="$JDK25_DIR"
    fi
    
    if [ -n "$default_jdk" ]; then
        echo "# Java - 默认 JDK" >> "$SHELL_RC"
        echo "export JAVA_HOME=\"$default_jdk\"" >> "$SHELL_RC"
        echo 'export PATH="$JAVA_HOME/bin:$PATH"' >> "$SHELL_RC"
        echo "" >> "$SHELL_RC"
    fi
    
    # JDK 切换命令
    echo "# JDK 切换命令" >> "$SHELL_RC"
    echo "alias use-jdk8='export JAVA_HOME=\"$JDK8_DIR\" && export PATH=\"\$JAVA_HOME/bin:\$PATH\" && echo \"已切换到 JDK 8: \$JAVA_HOME\"'" >> "$SHELL_RC"
    echo "alias use-jdk17='export JAVA_HOME=\"$JDK17_DIR\" && export PATH=\"\$JAVA_HOME/bin:\$PATH\" && echo \"已切换到 JDK 17: \$JAVA_HOME\"'" >> "$SHELL_RC"
    echo "alias use-jdk25='export JAVA_HOME=\"$JDK25_DIR\" && export PATH=\"\$JAVA_HOME/bin:\$PATH\" && echo \"已切换到 JDK 25: \$JAVA_HOME\"'" >> "$SHELL_RC"
    echo "" >> "$SHELL_RC"
    echo "# <<< dev-env-setup <<<" >> "$SHELL_RC"

    print_success "环境变量配置完成"
}

# ============================================
# 交互式菜单
# ============================================

show_menu() {
    print_header "开发环境安装脚本"
    
    echo "请选择要安装的组件（多选，用空格分隔）："
    echo ""
    echo "  [1] Maven 3.8.1"
    echo "  [2] JDK 8"
    echo "  [3] JDK 17"
    echo "  [4] JDK 25"
    echo "  [0] 全部安装"
    echo "  [q] 退出"
    echo ""
    
    # 显示已安装状态
    echo "当前安装状态："
    [ -d "$MAVEN_DIR" ] && echo -e "  ${GREEN}✓${NC} Maven 3.8.1 已安装" || echo -e "  ${YELLOW}○${NC} Maven 3.8.1 未安装"
    [ -d "$JDK8_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 8 已安装" || echo -e "  ${YELLOW}○${NC} JDK 8 未安装"
    [ -d "$JDK17_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 17 已安装" || echo -e "  ${YELLOW}○${NC} JDK 17 未安装"
    [ -d "$JDK25_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 25 已安装" || echo -e "  ${YELLOW}○${NC} JDK 25 未安装"
    echo ""
    
    read -p "请输入选项（如: 1 2 3）: " choices
    
    if [ "$choices" = "q" ] || [ "$choices" = "Q" ]; then
        echo "退出安装"
        exit 0
    fi
    
    for choice in $choices; do
        case $choice in
            0)
                INSTALL_MAVEN=true
                INSTALL_JDK8=true
                INSTALL_JDK17=true
                INSTALL_JDK25=true
                ;;
            1) INSTALL_MAVEN=true ;;
            2) INSTALL_JDK8=true ;;
            3) INSTALL_JDK17=true ;;
            4) INSTALL_JDK25=true ;;
            *)
                print_error "无效选项: $choice"
                ;;
        esac
    done
}

# ============================================
# 结果展示
# ============================================

show_result() {
    print_header "安装完成"
    
    echo "已安装的组件："
    [ -d "$MAVEN_DIR" ] && echo -e "  ${GREEN}✓${NC} Maven 3.8.1: $MAVEN_DIR"
    [ -d "$JDK8_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 8: $JDK8_DIR"
    [ -d "$JDK17_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 17: $JDK17_DIR"
    [ -d "$JDK25_DIR" ] && echo -e "  ${GREEN}✓${NC} JDK 25: $JDK25_DIR"
    
    echo ""
    echo "环境变量配置："
    [ -d "$MAVEN_DIR" ] && echo -e "  MAVEN_HOME=$MAVEN_DIR"
    
    # 显示默认 JAVA_HOME
    if [ -d "$JDK8_DIR" ]; then
        echo -e "  JAVA_HOME=$JDK8_DIR ${YELLOW}(默认)${NC}"
    elif [ -d "$JDK17_DIR" ]; then
        echo -e "  JAVA_HOME=$JDK17_DIR ${YELLOW}(默认)${NC}"
    elif [ -d "$JDK25_DIR" ]; then
        echo -e "  JAVA_HOME=$JDK25_DIR ${YELLOW}(默认)${NC}"
    fi
    
    echo ""
    echo "JDK 切换命令："
    echo "  use-jdk8   - 切换到 JDK 8"
    echo "  use-jdk17  - 切换到 JDK 17"
    echo "  use-jdk25  - 切换到 JDK 25"
    
    echo ""
    echo -e "${GREEN}请执行以下命令使配置生效：${NC}"
    echo -e "  ${BLUE}source ~/.zshrc${NC}"
}

# ============================================
# 主函数
# ============================================

main() {
    # 确保 dev 目录存在
    ensure_dir "$DEV_DIR"
    
    # 显示菜单
    show_menu
    
    # 检查是否选择了组件
    if [ "$INSTALL_MAVEN" = false ] && [ "$INSTALL_JDK8" = false ] && [ "$INSTALL_JDK17" = false ] && [ "$INSTALL_JDK25" = false ]; then
        print_warning "未选择任何组件，退出安装"
        exit 0
    fi
    
    # 确认安装
    echo ""
    print_info "即将安装以下组件："
    [ "$INSTALL_MAVEN" = true ] && echo "  - Maven 3.8.1"
    [ "$INSTALL_JDK8" = true ] && echo "  - JDK 8"
    [ "$INSTALL_JDK17" = true ] && echo "  - JDK 17"
    [ "$INSTALL_JDK25" = true ] && echo "  - JDK 25"
    echo ""
    
    read -p "确认安装？(y/n): " confirm
    if [ "$confirm" != "y" ] && [ "$confirm" != "Y" ]; then
        echo "取消安装"
        exit 0
    fi
    
    # 执行安装
    print_header "开始安装"
    
    [ "$INSTALL_MAVEN" = true ] && install_maven
    [ "$INSTALL_JDK8" = true ] && install_jdk8
    [ "$INSTALL_JDK17" = true ] && install_jdk17
    [ "$INSTALL_JDK25" = true ] && install_jdk25
    
    # 配置环境变量
    configure_env
    
    # 显示结果
    show_result
}

# 运行主函数
main
