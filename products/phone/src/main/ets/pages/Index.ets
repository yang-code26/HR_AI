// 应用入口：顶部标题栏 + 全宽内容区 + 底部导航
// 移动端布局（方案一）：取消左侧 148vp 侧栏，把整屏宽度交还内容
import { Theme } from '@hrai/uicomponent'
import { Dashboard } from '@hrai/dashboard'
import { TalentProfile } from '@hrai/talent'
import { Performance } from '@hrai/performance'
import { BiasDetection } from '@hrai/bias'
import { Report } from '@hrai/report'
import { router, promptAction } from '@kit.ArkUI'
import { AuthUser, authSvc, maskPhone, roleBadge, roleLabel, UserRole } from '../auth/AuthService'
import { setViewer } from '@hrai/datastore'
import { trackSvc } from '@hrai/utils'

interface NavItem {
  title: string   // 底部导航短名
  full: string    // 顶部标题完整名
  badge: string
}

@Entry
@Component
struct Index {
  @StorageLink('navTab') @Watch('onTabChange') current: number = 0
  @State userPhone: string = ''
  @State userRole: string = 'student'
  @State ready: boolean = false   // 身份写入完成后才渲染内容，避免子页面读到默认视角
  private navItems: NavItem[] = [
    { title: '驾驶舱', full: '实验驾驶舱', badge: '舱' },
    { title: '画像', full: '人才画像', badge: '像' },
    { title: '绩效', full: '绩效预测', badge: '绩' },
    { title: '偏见', full: '偏见检测', badge: '偏' },
    { title: '报告', full: '实验报告', badge: '报' }
  ]

  async aboutToAppear(): Promise<void> {
    const user: AuthUser | null = await authSvc.currentUser()
    if (user === null) {
      router.replaceUrl({ url: 'pages/Login' })
      return
    }
    this.userPhone = user.phone
    this.userRole = user.role
    setViewer(user.role, user.phone, user.studentNo)
    this.ready = true
    // 学生登录上报（阶段三：操作记录上云）
    if (user.role === 'student') {
      const sn: string = user.studentNo !== undefined ? user.studentNo : ''
      trackSvc.track('登录平台', sn)
    }
  }

  /** 页签切换上报 */
  onTabChange(): void {
    trackSvc.track('切换页面', this.navItems[this.current].full)
  }

  // 点头像：显示账号信息，可退出登录
  private async showAccount(): Promise<void> {
    const role: UserRole = this.userRole === 'teacher' ? 'teacher' : 'student'
    const res = await promptAction.showDialog({
      title: roleLabel(role) + '账号',
      message: maskPhone(this.userPhone),
      buttons: [
        { text: '退出登录', color: Theme.danger },
        { text: '取消', color: Theme.textSub }
      ]
    })
    if (res.index === 0) {
      await authSvc.logout()
      trackSvc.reset()
      router.replaceUrl({ url: 'pages/Login' })
    }
  }

  build() {
    Column() {
      // 顶部标题栏
      Row() {
        Text('◈')
          .fontSize(15)
          .fontColor(Theme.primary)
        Text(this.navItems[this.current].full)
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor(Theme.textMain)
          .margin({ left: 6 })
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(this.userRole === 'teacher' ? '全班视图' : '个人视图')
          .fontSize(11)
          .fontColor(this.userRole === 'teacher' ? '#1D5FA8' : '#3C7A3C')
          .backgroundColor(this.userRole === 'teacher' ? '#EAF1FF' : '#E8F5E9')
          .borderRadius(4)
          .padding({ left: 8, right: 8, top: 3, bottom: 3 })
          .maxLines(1)
          .flexShrink(0)
        Text(roleBadge(this.userRole === 'teacher' ? 'teacher' : 'student'))
          .fontSize(11)
          .fontColor('#FFFFFF')
          .backgroundColor(Theme.primary)
          .borderRadius(14)
          .width(28)
          .height(28)
          .textAlign(TextAlign.Center)
          .lineHeight(28)
          .margin({ left: 8 })
          .flexShrink(0)
          .onClick(() => {
            this.showAccount()
          })
      }
      .width('100%')
      .height(52)
      .padding({ left: 16, right: 16 })
      .backgroundColor(Theme.bgCard)
      .border({ width: { bottom: 1 }, color: Theme.border })

      // 内容区（全宽）：身份写入后再渲染，保证每个页面拿到的是当前角色
      if (this.ready) {
        if (this.current === 0) {
          Dashboard().layoutWeight(1)
        } else if (this.current === 1) {
          TalentProfile().layoutWeight(1)
        } else if (this.current === 2) {
          Performance().layoutWeight(1)
        } else if (this.current === 3) {
          BiasDetection().layoutWeight(1)
        } else {
          Report().layoutWeight(1)
        }
      } else {
        Column().layoutWeight(1)
      }

      // 底部导航
      Row() {
        ForEach(this.navItems, (item: NavItem, i: number) => {
          Column() {
            Text(item.badge)
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.current === i ? '#FFFFFF' : Theme.textSub)
              .backgroundColor(this.current === i ? Theme.primary : Theme.bgPage)
              .borderRadius(5)
              .width(26)
              .height(18)
              .textAlign(TextAlign.Center)
              .lineHeight(18)
            Text(item.title)
              .fontSize(10)
              .fontWeight(this.current === i ? FontWeight.Medium : FontWeight.Normal)
              .fontColor(this.current === i ? Theme.primary : Theme.textSub)
              .margin({ top: 3 })
          }
          .layoutWeight(1)
          .height('100%')
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            this.current = i
          })
        }, (item: NavItem) => item.title)
      }
      .width('100%')
      .height(56)
      .backgroundColor(Theme.bgCard)
      .border({ width: { top: 1 }, color: Theme.border })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.bgPage)
  }
}
