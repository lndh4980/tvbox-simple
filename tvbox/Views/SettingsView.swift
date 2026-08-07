import SwiftUI

struct SettingsView: View {
    @ObservedObject private var service = TVBoxService.shared
    @State private var inputURL: String = ""
    @State private var showingAlert = false
    @State private var alertTitle = ""
    @State private var alertMessage = ""

    // Sample config URLs for users to try
    let sampleConfigs = [
        ("FongMi", "https://ghproxy.com/https://raw.githubusercontent.com/gaotianliuyun/fongmi/main/json/config.json"),
        ("唐三", "https://gh.t4tv.hz.cz/newtang.bmp"),
        ("俊于", "https://agit.ai/YuanOps/raw/branch/master/tvbox/junyu.json"),
    ]

    var body: some View {
        NavigationStack {
            List {
                // Config URL Section
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("配置地址")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        TextField("输入 TVBox 配置地址...", text: $inputURL)
                            .textFieldStyle(.roundedBorder)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)

                        Button {
                            Task {
                                service.configURL = inputURL
                                await service.fetchConfig()
                                if service.errorMessage == nil && !service.allChannels.isEmpty {
                                    alertTitle = "加载成功"
                                    alertMessage = "已加载 \(service.allChannels.count) 个频道"
                                } else {
                                    alertTitle = "加载失败"
                                    alertMessage = service.errorMessage ?? "请检查配置地址是否正确"
                                }
                                showingAlert = true
                            }
                        } label: {
                            HStack {
                                Spacer()
                                Text("加载配置")
                                    .fontWeight(.semibold)
                                if service.isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle())
                                        .padding(.leading, 8)
                                }
                                Spacer()
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(inputURL.isEmpty || service.isLoading)
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("配置")
                } footer: {
                    Text("输入 TVBox 配置文件地址（JSON 格式），也可以直接输入仓库 raw 地址")
                }

                // Quick Configs Section
                Section {
                    ForEach(sampleConfigs, id: \.0) { name, url in
                        Button {
                            inputURL = url
                        } label: {
                            HStack {
                                VStack(alignment: .leading) {
                                    Text(name)
                                        .foregroundColor(.primary)
                                    Text(url)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                                Image(systemName: "doc.on.clipboard")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                } header: {
                    Text("快捷配置")
                } footer: {
                    Text("点击可快速填入地址，然后点击「加载配置」")
                }

                // Status Section
                if !service.allChannels.isEmpty {
                    Section {
                        LabeledContent("频道数量", value: "\(service.allChannels.count)")
                        if !service.configURL.isEmpty {
                            LabeledContent("配置地址", value: service.configURL)
                        }
                    } header: {
                        Text("当前状态")
                    }
                }

                // About Section
                Section {
                    LabeledContent("版本", value: "1.0.0")
                    LabeledContent("最低系统", value: "iOS 16.0+")
                    LabeledContent("播放器", value: "VLCKit")
                } header: {
                    Text("关于")
                } footer: {
                    Text("支持 TVBox JSON 配置格式，包括频道直播源和分类列表")
                }
            }
            .navigationTitle("设置")
            .alert(alertTitle, isPresented: $showingAlert) {
                Button("确定", role: .cancel) {}
            } message: {
                Text(alertMessage)
            }
            .onAppear {
                inputURL = service.configURL
            }
        }
    }
}
