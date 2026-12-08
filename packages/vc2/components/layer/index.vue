<template>
  <dialog
    ref="el"
    :class="['vc-layer', { def: !isDefAni }]"
    @click="onClick"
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

const isDefAni = computed(() => !!currentTargetEl.value)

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

function show(e: MouseEvent) {
  return new Promise(async (resolve, reject) => {
    if (!el.value) {
      reject('el is null')
      return
    }

    if (e) {
      // 需要处理ts类型错误
      currentTargetEl.value = (e.currentTarget || e.target) as HTMLElement

      if (currentTargetEl.value) {
        currentTargetEl.value.style.viewTransitionName = 'screenDialog-open'
      }

      const transition = document.startViewTransition(() => {
        if (currentTargetEl.value)
          currentTargetEl.value.style.viewTransitionName = ''

        el.value.style.viewTransitionName = 'screenDialog-open'
        el.value?.showModal()
        isOpen.value = true

        resolve(true)
      })

      try {
        await transition.finished
      } finally {
        el.value.style.viewTransitionName = ''
      }
    } else {
      el.value.showModal()
      isOpen.value = true
      currentTargetEl.value = null

      resolve(true)
    }

    emits('update:show', true)
  })
}

function close() {
  return new Promise(async (resolve, reject) => {
    if (!el.value) {
      reject('el is null')
      return
    }

    if (currentTargetEl.value) {
      el.value.style.viewTransitionName = 'screenDialog-hide'

      const transition = document.startViewTransition(() => {
        if (el.value) el.value.style.viewTransitionName = ''

        if (currentTargetEl.value) {
          currentTargetEl.value.style.viewTransitionName = 'screenDialog-hide'
        }

        el.value?.close('close')
        isOpen.value = false

        resolve(true)
      })

      try {
        await transition.finished
      } finally {
        if (currentTargetEl.value) {
          currentTargetEl.value.style.viewTransitionName = ''
          currentTargetEl.value = null
        }
      }
    } else {
      el.value.close('close')
      isOpen.value = false
      resolve(true)
    }
  })
}

function onClick(e: MouseEvent) {
  if (e.target === el.value) {
    close()
  }
}

function onClose(e: EventInit) {
  if (el.value.returnValue !== 'close') {
    close()
  } else {
    console.warn('close', el.value.returnValue)
    emits('update:show', false)
  }
  console.warn('close', el.value.returnValue)
}

defineExpose({
  show,
  close
})
</script>
