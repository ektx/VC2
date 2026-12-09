#!/usr/bin/env bash

# 获取当前分支
GIT_STATUS=$(git branch --show-current)

# if [ $GIT_STATUS != 'dev' ]; then 
#   echo "请选择 Dev 分支进行发布"
#   exit 0
# fi

# 合并分支
# git checkout master
# git merge dev
echo -e "\n🚚 选择发布地址"

REGISTRY=""
address=(
  "Local"
  "NPM"
)

select add in ${address[@]}
do
  if [ $add = 'Local' ];then
    REGISTRY="--registry http://localhost:4873"
    break
  else
    REGISTRY="--registry https://registry.npmjs.org"
    break
  fi
done

echo $REGISTRY

# 验证登录状态
echo -e "\n🔐 验证登录状态"
if NPM_USER=$(npm whoami $REGISTRY 2>/dev/null); then
  echo -e "已登录: $NPM_USER"
else
  echo -e "⚠️  未登录 $REGISTRY"
  read -r -p "是否现在登录? [y/N]" ans
  case $ans in
    [yY][eE][sS]|[yY])
      npm login $REGISTRY
      if NPM_USER=$(npm whoami $REGISTRY 2>/dev/null); then
        echo -e "已登录: $NPM_USER"
      else
        echo -e "❌ 登录失败，已退出"
        exit 1
      fi
      ;;
    *)
      echo -e "❌ 未登录，无法发布"
      exit 1
      ;;
  esac
fi

# 包名从 package.json 读取，避免与仓库实际包名不一致
PKG_NAME=$(node -p "require('./package.json').name")

echo -e "\n🔖 选择发布的版本标签"
PUBLISH_TAG=""
tags=(
  "latest"
  "beta"
)
select tag in ${tags[@]}
do
  if [ $tag = 'latest' ];then
    PUBLISH_TAG="latest"
    break
  else
    PUBLISH_TAG="beta"
    break
  fi
done

echo -e "\n"
read -r -p "🗑  是否需要回收版本? [y/N]" input
echo ""
NEED_UNPUBLISH=0
case $input in 
  [yY][eE][sS]|[yY])
    echo "Yes"
    npm unpublish $REGISTRY --force
    NEED_UNPUBLISH=1
    ;;
  *)
    echo "No"
    ;;
esac

# 获取版本信息
VERSION=$(node -p "require('./package.json').version")
ONLINE_VERSION=$(npm show "$PKG_NAME" dist-tags.latest $REGISTRY 2>/dev/null)

echo $VERSION

if [ $PUBLISH_TAG == "beta" ]
then
  ONLINE_VERSION=$(npm show "$PKG_NAME" dist-tags.beta $REGISTRY 2>/dev/null)
fi 

if [ $NEED_UNPUBLISH == 0 ] 
then
  echo -e "\n📇 版本信息验证"
  echo -e "线上版本: $ONLINE_VERSION"
  echo -e "当前版本: $VERSION"

  if [ "$VERSION" == "$ONLINE_VERSION" ]
  then
    echo -e "\n⚠️ 与上一个版本相同"
    exit 0
  fi
fi

echo -e "\n🔨 开始编译"

# 清空 lib 目录
echo -e "\n🗑 清空 lib 目录"
rm -rf lib

if ! npm run build; then
  echo -e "\n❌ 编译失败，已终止发布"
  exit 1
fi

echo -e "\n🚀 提交版本"

npm publish --tag $PUBLISH_TAG $REGISTRY
