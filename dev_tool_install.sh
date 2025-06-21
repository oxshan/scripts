#!/bin/bash

# 日志文件
LOG_FILE="$HOME/dev_tool_install.log"
exec 1>>"$LOG_FILE" 2>&1
echo "[$(date)] 脚本开始执行..." >&2

# 定义变量
JDK8_VERSION="8"
JDK21_VERSION="21"
JDK17_VERSION="17"
MAVEN_VERSION="3.8.1"

JDK8_URL="http://34.96.177.54/files/jdk8.tar.gz"
JDK21_URL="http://34.96.177.54/files/jdk21.tar.gz"
JDK17_URL="http://34.96.177.54/files/jdk17.tar.gz"
MAVEN_URL="http://34.96.177.54/files/maven381.tar.gz"

INSTALL_DIR="/Users/ysy/dev"
MAVEN_INSTALL_DIR="/Users/ysy/dev"

JDK21_DIR="${INSTALL_DIR}/jdk${JDK21_VERSION}"
JDK8_DIR="${INSTALL_DIR}/jdk${JDK8_VERSION}"
JDK17_DIR="${INSTALL_DIR}/jdk${JDK17_VERSION}"
MAVEN_DIR="${MAVEN_INSTALL_DIR}/apache-maven-${MAVEN_VERSION}"

ZSHRC="$HOME/.zshrc"

TEMP_DIR="/tmp/install_files"


# 需要安装的软件列表
# SOFTWARE_LIST=("jdk8" "jdk21" "jdk17" "maven")
SOFTWARE_LIST=("jdk8" "maven")
SELECTED_SOFTWARE=()

# 检测架构
ARCH=$(uname -m)
if [ "$ARCH" = "arm64" ]; then
    echo "[$(date)] 检测到 Apple Silicon (arm64)，使用 x64 兼容模式" >&2
else
    echo "[$(date)] 检测到 Intel (x86_64)" >&2
fi

# 检查依赖
check_dependency() {
    local dep=$1
    if ! command -v "$dep" &> /dev/null; then
        echo "[$(date)] 错误：需要 ${dep}，请先安装（如通过 Homebrew: brew install ${dep})" >&2
        exit 1
    fi
}
check_dependency curl
check_dependency tar

# 检查安装目录权限
if [ ! -w "$INSTALL_DIR" ] || [ ! -w "/opt" ]; then
    echo "[$(date)] 错误：无写入权限到 ${INSTALL_DIR} 或 /opt，请以 sudo 运行脚本" >&2
    exit 1
fi

# 选择要安装的软件
SELECTED_SOFTWARE=("${SOFTWARE_LIST[@]}")

# 下载并解压
download_and_extract() {
    local name=$1 url=$2 filename=$3 dest_dir=$4
    echo "[$(date)] 正在下载 ${name}..." >&2
    curl -L -o "${TEMP_DIR}/${filename}" "$url"
    if [ $? -ne 0 ]; then
        echo "[$(date)] 错误：下载 ${name} 失败，请检查网络或 URL" >&2
        rm -rf "$TEMP_DIR"
        exit 1
    fi
    echo "[$(date)] 解压 ${filename} 到 ${dest_dir}..." >&2
    sudo mkdir -p "$dest_dir"
    sudo tar -zxf "${TEMP_DIR}/${filename}" -C "$dest_dir"
    if [ $? -ne 0 ]; then
        echo "[$(date)] 错误：解压 ${name} 失败" >&2
        rm -rf "$TEMP_DIR"
        exit 1
    fi
}

# 创建临时目录
mkdir -p "$TEMP_DIR"

# 安装选中的软件
for software in "${SELECTED_SOFTWARE[@]}"; do
    case "$software" in
        "jdk21")
            download_and_extract "jdk21" "$JDK21_URL" "${JDK21_VERSION}.tar.gz" "$INSTALL_DIR"
            ;;
        "jdk8")
            download_and_extract "jdk8" "$JDK8_URL" "${JDK8_VERSION}.tar.gz" "$INSTALL_DIR"
            ;;
        "maven")
            download_and_extract "maven381" "$MAVEN_URL" "maven381.tar.gz" "$MAVEN_INSTALL_DIR"
            ;;
    esac
done

# 清理临时文件
rm -rf "$TEMP_DIR"

# 验证解压结果
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk21" ]] && [ ! -d "$JDK21_DIR" ]; then
    echo "[$(date)] 错误：未找到 ${JDK21_DIR}" >&2
    exit 1
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk8" ]] && [ ! -d "$JDK8_DIR" ]; then
    echo "[$(date)] 错误：未找到 ${JDK8_DIR}" >&2
    exit 1
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "maven" ]] && [ ! -d "$MAVEN_DIR" ]; then
    echo "[$(date)] 错误：未找到 ${MAVEN_DIR}" >&2
    exit 1
fi

# 配置环境变量
if [ -f "$ZSHRC" ]; then
    echo "[$(date)] 配置环境变量..." >&2
    cp "$ZSHRC" "${ZSHRC}.backup-$(date +%F-%H%M%S)"
    
    # 移除旧配置
    # sed -i '' '/export JAVA_HOME=/d' "$ZSHRC"
    # sed -i '' '/export PATH.*JAVA_HOME/d' "$ZSHRC"
    # sed -i '' '/export MAVEN_HOME=/d' "$ZSHRC"
    # sed -i '' '/export PATH.*M2_HOME/d' "$ZSHRC"
    
    # 添加新配置
    if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk21" ]]; then
        echo "export JAVA_21_HOME=${JDK21_DIR}/Contents/Home" >> "$ZSHRC"
        echo 'export PATH="$JAVA_21_HOME/bin:$PATH"' >> "$ZSHRC"
    elif [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk8" ]]; then
        echo "export JAVA_8_HOME=${JDK8_DIR}/Contents/Home" >> "$ZSHRC"
        echo 'export PATH="$JAVA_8_HOME/bin:$PATH"' >> "$ZSHRC"
    fi
    if [[ "${SELECTED_SOFTWARE[*]}" =~ "maven" ]]; then
        echo "export MAVEN_HOME=${MAVEN_DIR}" >> "$ZSHRC"
        echo 'export PATH="$MAVEN_HOME/bin:$PATH"' >> "$ZSHRC"
    fi
    
    source "$ZSHRC"
else
    echo "[$(date)] 警告：未找到 ${ZSHRC}，请手动配置环境变量：" >&2
    if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk21" ]]; then
        echo "   export JAVA_21_HOME=${JDK21_DIR}/Contents/Home" >&2
        echo '   export PATH="$JAVA_21_HOME/bin:$PATH"' >&2
    elif [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk8" ]]; then
        echo "   export JAVA_8_HOME=${JDK8_DIR}/Contents/Home" >&2
        echo '   export PATH="$JAVA_8_HOME/bin:$PATH"' >&2
    fi
    if [[ "${SELECTED_SOFTWARE[*]}" =~ "maven" ]]; then
        echo "   export MAVEN_HOME=${MAVEN_DIR}" >&2
        echo '   export PATH="$MAVEN_HOME/bin:$PATH"' >&2
    fi
    echo "请添加到 ~/.zshrc 或 ~/.bashrc 并运行 source ~/.zshrc" >&2
fi

# 验证安装
echo "[$(date)] 验证安装..." >&2
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk21" ]] && command -v java &> /dev/null; then
    echo "[$(date)] JDK 21 版本信息:" >&2
    java -version >&2
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk8" ]] && command -v java &> /dev/null; then
    echo "[$(date)] JDK 8 版本信息:" >&2
    "${JDK8_DIR}/Contents/Home/bin/java" -version >&2
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk17" ]] && command -v mvn &> /dev/null; then
    echo "[$(date)] Maven 版本信息:" >&2
    mvn -version >&5
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "maven" ]] && command -v mvn &> /dev/null; then
    echo "[$(date)] Maven 版本信息:" >&2
    mvn -version >&5
fi

# 检查验证结果
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk21" ]] && ! "${JDK21_DIR}/Contents/Home/bin/java" -version &> /dev/null; then
    echo "[$(date)] 错误：JDK 21 验证失败，请检查 ${JDK21_DIR}/Contents/Home/bin/java" >&2
    exit 1
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "jdk8" ]] && ! "${JDK8_DIR}/Contents/Home/bin/java" -version &> /dev/null; then
    echo "[$(date)] 错误：JDK 8 验证失败，请检查 ${JDK8_DIR}/Contents/Home/bin/java" >&2
    exit 1
fi
if [[ "${SELECTED_SOFTWARE[*]}" =~ "maven" ]] && ! command -v mvn &> /dev/null; then
    echo "[$(date)] 错误：Maven 验证失败，请检查 ${MAVEN_DIR}/bin/mvn" >&2
    exit 1
fi

echo "[$(date)] 安装和配置完成！" >&2
echo "日志已保存到 ${LOG_FILE}" >&2
echo "JDK 21: ${JDK21_DIR}" >&2
echo "JDK 8: ${JDK8_DIR}" >&2
echo "Maven: ${MAVEN_DIR}" >&2
echo "运行 Java: java -version" >&2
echo "运行 Maven: mvn -version" >&2