import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationView {
            List {
                Section("账号") {
                    NavigationLink("账号与安全") {
                        Text("账号与安全设置")
                            .navigationTitle("账号与安全")
                    }
                    NavigationLink("隐私设置") {
                        Text("隐私设置页面")
                            .navigationTitle("隐私设置")
                    }
                }

                Section("通用") {
                    Toggle("深色模式", isOn: .constant(false))
                    NavigationLink("通知设置") {
                        Text("通知设置页面")
                            .navigationTitle("通知设置")
                    }
                    NavigationLink("清除缓存") {
                        Text("缓存已清除")
                            .navigationTitle("清除缓存")
                    }
                }

                Section("关于") {
                    HStack {
                        Text("版本号")
                        Spacer()
                        Text("1.0.0")
                            .foregroundColor(.secondary)
                    }
                    NavigationLink("用户协议") {
                        Text("用户协议内容")
                            .navigationTitle("用户协议")
                    }
                    NavigationLink("隐私政策") {
                        Text("隐私政策内容")
                            .navigationTitle("隐私政策")
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        dismiss()
                    }
                }
            }
        }
    }
}
