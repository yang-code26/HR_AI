// 登录 / 注册（同一页切换）
// 账号规则：手机号 + 密码，身份二选一（学生 / 教师）
import { Theme } from '@hrai/uicomponent'
import { router } from '@kit.ArkUI'
import { AuthResult, authSvc, isValidPhone, UserRole } from '../auth/AuthService'

@Entry
@Component
struct Login {
  @State mode: number = 0          // 0 登录，1 注册
  @State phone: string = ''
  @State studentNo: string = ''
  @State pwd: string = ''
  @State pwd2: string = ''
  @State role: string = 'student'  // student | teacher
  @State err: string = ''
  @State loading: boolean = false

  private isRegister(): boolean {
    return this.mode === 1
  }

  private switchMode(m: number): void {
    this.mode = m
    this.err = ''
    this.pwd = ''
    this.pwd2 = ''
  }

  /** 学号格式：S2026 + 001~216 */
  private validStudentNo(): boolean {
    const sn: string = this.studentNo.trim().toUpperCase()
    if (!/^S2026\d{3}$/.test(sn)) {
      return false
    }
    const n: number = Number(sn.substring(5))
    return n >= 1 && n <= 216
  }

  private async submit(): Promise<void> {
    if (this.loading) {
      return
    }
    this.err = ''
    if (!isValidPhone(this.phone.trim())) {
      this.err = '请输入 11 位有效手机号'
      return
    }
    if (this.pwd.length < 6) {
      this.err = '密码至少 6 位'
      return
    }
    if (this.isRegister() && this.pwd !== this.pwd2) {
      this.err = '两次输入的密码不一致'
      return
    }
    if (this.isRegister() && this.role === 'student' && !this.validStudentNo()) {
      this.err = '学号格式：S2026 + 三位数字（001~216），如 S2026108'
      return
    }
    this.loading = true
    try {
      const r: UserRole = this.role === 'teacher' ? 'teacher' : 'student'
      const sn: string = this.studentNo.trim().toUpperCase()
      const res: AuthResult = this.isRegister()
        ? await authSvc.register(this.phone.trim(), this.pwd, r, sn)
        : await authSvc.login(this.phone.trim(), this.pwd, r)
      if (!res.ok) {
        this.err = res.message
        return
      }
      router.replaceUrl({ url: 'pages/Index' })
    } catch (e) {
      this.err = '操作失败，请重试'
    } finally {
      this.loading = false
    }
  }

  @Builder
  fieldLabel(txt: string) {
    Text(txt)
      .fontSize(12)
      .fontColor(Theme.textSub)
      .width('100%')
      .margin({ bottom: 6 })
  }

  @Builder
  roleChip(value: string, txt: string, desc: string) {
    Column() {
      Text(txt)
        .fontSize(14)
        .fontWeight(this.role === value ? FontWeight.Medium : FontWeight.Normal)
        .fontColor(this.role === value ? Theme.primary : Theme.textMain)
      Text(desc)
        .fontSize(11)
        .fontColor(this.role === value ? Theme.primary : Theme.textSub)
        .margin({ top: 2 })
    }
    .layoutWeight(1)
    .padding({ top: 9, bottom: 9 })
    .backgroundColor(this.role === value ? '#EEF1FA' : Theme.bgPage)
    .borderRadius(8)
    .border({
      width: 1,
      color: this.role === value ? Theme.primary : Theme.border
    })
    .onClick(() => {
      this.role = value
      this.err = ''
    })
  }

  build() {
    Column() {
      // 品牌区
      Column() {
        Text('◈')
          .fontSize(34)
          .fontColor('#FFFFFF')
        Text('HR_AI 智能人才实验平台')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor('#FFFFFF')
          .margin({ top: 10 })
        Text('人才画像 · 绩效预测 · 偏见检测')
          .fontSize(12)
          .fontColor('#DDE4F7')
          .margin({ top: 6 })
      }
      .width('100%')
      .height(200)
      .justifyContent(FlexAlign.Center)
      .linearGradient({
        angle: 160,
        colors: [[Theme.primary, 0.0], ['#7C93DA', 1.0]]
      })

      Scroll() {
        Column() {
          // 表单卡片
          Column() {
            Row() {
              Text('登录')
                .fontSize(16)
                .fontWeight(this.isRegister() ? FontWeight.Normal : FontWeight.Medium)
                .fontColor(this.isRegister() ? Theme.textSub : Theme.textMain)
                .onClick(() => this.switchMode(0))
              Text('注册')
                .fontSize(16)
                .fontWeight(this.isRegister() ? FontWeight.Medium : FontWeight.Normal)
                .fontColor(this.isRegister() ? Theme.textMain : Theme.textSub)
                .margin({ left: 24 })
                .onClick(() => this.switchMode(1))
            }
            .width('100%')
            .margin({ bottom: 18 })

            this.fieldLabel('手机号')
            TextInput({ placeholder: '请输入 11 位手机号', text: this.phone })
              .type(InputType.PhoneNumber)
              .maxLength(11)
              .height(44)
              .fontSize(14)
              .backgroundColor(Theme.bgPage)
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.phone = v
                this.err = ''
              })

            if (this.isRegister() && this.role === 'student') {
              this.fieldLabel('学号')
              TextInput({ placeholder: 'S2026 + 三位数字，如 S2026108', text: this.studentNo })
                .maxLength(8)
                .height(44)
                .fontSize(14)
                .margin({ top: 14 })
                .backgroundColor(Theme.bgPage)
                .borderRadius(8)
                .padding({ left: 12, right: 12 })
                .onChange((v: string) => {
                  this.studentNo = v
                  this.err = ''
                })
            }

            this.fieldLabel('密码')
            TextInput({ placeholder: '至少 6 位', text: this.pwd })
              .type(InputType.Password)
              .maxLength(20)
              .height(44)
              .fontSize(14)
              .margin({ top: 14 })
              .backgroundColor(Theme.bgPage)
              .borderRadius(8)
              .padding({ left: 12, right: 12 })
              .onChange((v: string) => {
                this.pwd = v
                this.err = ''
              })

            if (this.isRegister()) {
              this.fieldLabel('确认密码')
              TextInput({ placeholder: '再输入一次密码', text: this.pwd2 })
                .type(InputType.Password)
                .maxLength(20)
                .height(44)
                .fontSize(14)
                .margin({ top: 14 })
                .backgroundColor(Theme.bgPage)
                .borderRadius(8)
                .padding({ left: 12, right: 12 })
                .onChange((v: string) => {
                  this.pwd2 = v
                  this.err = ''
                })
            }

            Text('身份')
              .fontSize(12)
              .fontColor(Theme.textSub)
              .width('100%')
              .margin({ top: 18, bottom: 6 })
            Row({ space: 10 }) {
              this.roleChip('student', '学生', '参与实验')
              this.roleChip('teacher', '教师', '查看结果')
            }
            .width('100%')

            if (this.err.length > 0) {
              Text(this.err)
                .fontSize(12)
                .fontColor(Theme.danger)
                .width('100%')
                .margin({ top: 12 })
            }

            Button(this.isRegister() ? '注册并进入' : '登录')
              .width('100%')
              .height(44)
              .fontSize(15)
              .fontColor('#FFFFFF')
              .backgroundColor(this.loading ? '#A9B6DF' : Theme.primary)
              .borderRadius(8)
              .margin({ top: 20 })
              .enabled(!this.loading)
              .onClick(() => {
                this.submit()
              })

            Row() {
              Text(this.isRegister() ? '已有账号？' : '还没有账号？')
                .fontSize(12)
                .fontColor(Theme.textSub)
              Text(this.isRegister() ? '去登录' : '立即注册')
                .fontSize(12)
                .fontColor(Theme.primary)
                .onClick(() => this.switchMode(this.isRegister() ? 0 : 1))
            }
            .margin({ top: 16 })
            .justifyContent(FlexAlign.Center)
            .width('100%')
          }
          .width('100%')
          .padding(20)
          .backgroundColor(Theme.bgCard)
          .borderRadius(12)
          .margin({ top: -36 })

          Text('账号云端保存，密码加密存储；断网时自动切换本机模式')
            .fontSize(11)
            .fontColor(Theme.textSub)
            .margin({ top: 16, bottom: 24 })
        }
        .width('100%')
        .padding({ left: 20, right: 20 })
      }
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Theme.bgPage)
  }
}
