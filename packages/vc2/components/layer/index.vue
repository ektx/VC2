<template>
  <dialog
    ref="el"
    :class="['vc-layer', { def: !isDefAni }]"
    @click="onClick"
    @cancel.prevent="onCancel"
    @close="onClose"
  >
    <slot name="header">
      <div class="header">
        <h1>{{ title }}</h1>
        <button @click.stop="close">
          <i class="vc-icon-close"></i>
        </button>
      </div>
    </slot>

    <slot></slot>

    <div v-if="$slots.footer" class="vc-layer--footer">
      <slot name="footer"></slot>
    </div>
  </dialog>
</template>

<script setup lang="ts">
import { computed, ref, useTemplateRef, watch } from 'vue'
import { layerProps } from './types'

defineOptions({
  name: 'VcLayer'
})

const { title = '标题', show: showProp } = defineProps(layerProps)
const emits = defineEmits(['update:show'])

const el = useTemplateRef('el')
const isOpen = ref(false)
const currentTargetEl = ref<HTMLElement | null>(null)

/** 是否走浏览器原生 def 动画(没有触发元素时) */
const isDefAni = computed(() => !!currentTargetEl.value)

/** 防重入:关闭动画进行中 / 打开动画进行中 */
let transitioning = false
/** 标记本次 close 是否由内部程序触发,避免 onClose 重复处理 */
let internalClosing = false

watch(
  () => showProp,
  val => {
    if (val) {
      show(null)
    } else {
      close()
    }
  }
)

function show(e: MouseEvent | null) {
  return new Promise<boolean>(async (resolve, reject) => {
    if (!el.value) return reject('el is null')
    if (isOpen.value) return resolve(true)

    // 没有触发元素:直接显示,走 def 原生动画
    if (!e) {
      el.value.showModal()
      isOpen.value = true
      currentTargetEl.value = null
      emits('update:show', true)
      return resolve(true)
    }

    const target = (e.currentTarget || e.target) as HTMLElement
    currentTargetEl.value = target

    // old 快照:按钮带 open
    target.style.viewTransitionName = 'screenDialog-open'
    // 确保 dialog 此时无 name
    el.value.style.viewTransitionName = ''

    transitioning = true

    const transition = document.startViewTransition(() => {
      // new 快照:按钮清空,dialog 带 open
      target.style.viewTransitionName = ''
      el.value!.style.viewTransitionName = 'screenDialog-open'
      el.value!.showModal()
      isOpen.value = true
    })

    try {
      await transition.finished
    } finally {
      if (el.value) el.value.style.viewTransitionName = ''
      target.style.viewTransitionName = ''
      transitioning = false
    }

    emits('update:show', true)
    resolve(true)
  })
}

function close() {
  return new Promise<boolean>(async (resolve, reject) => {
    if (!el.value) return reject('el is null')
    if (!isOpen.value) return resolve(true)
    if (transitioning) return resolve(false)

    const target = currentTargetEl.value

    // 没有触发元素:直接关闭,走 def 原生动画
    if (!target) {
      internalClosing = true
      el.value.close('close')
      isOpen.value = false
      emits('update:show', false)
      return resolve(true)
    }

    transitioning = true

    // 1. old 快照:dialog 带 hide,按钮必须无 name
    target.style.viewTransitionName = ''
    el.value.style.viewTransitionName = 'screenDialog-hide'

    // 2. 启动过渡
    const transition = document.startViewTransition(() => {
      // 3. new 快照:按钮带 hide(作为 morph 目标),dialog 清空并关闭
      target.style.viewTransitionName = 'screenDialog-hide'
      el.value!.style.viewTransitionName = ''
      internalClosing = true
      el.value!.close('close')
      isOpen.value = false
    })

    try {
      await transition.finished
    } finally {
      target.style.viewTransitionName = ''
      if (el.value) el.value.style.viewTransitionName = ''
      transitioning = false
      currentTargetEl.value = null
    }

    emits('update:show', false)
    resolve(true)
  })
}

function onClick(e: Event) {
  // @ts-ignore
  if (e.pseudoTarget?.type === '::backdrop') {
    close()
  }
}

function onCancel() {
  // ESC:阻止浏览器默认关闭,统一走我们的 close()
  close()
}

function onClose() {
  // 只同步状态,绝不在这里再调 close()
  if (internalClosing) {
    internalClosing = false
    return
  }
  // 外部直接调用 el.close() 绕过组件方法时,兜底同步
  isOpen.value = false
  currentTargetEl.value = null
  emits('update:show', false)
}

defineExpose({
  show,
  close
})
</script>
