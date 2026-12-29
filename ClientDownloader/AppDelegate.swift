import UIKit
import Foundation

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.backgroundColor = UIColor(hex: 0xF3F0FA)
        window.rootViewController = DownloadViewController()
        window.makeKeyAndVisible()
        self.window = window
        return true
    }
}

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1.0) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255.0,
            green: CGFloat((hex >> 8) & 0xFF) / 255.0,
            blue: CGFloat(hex & 0xFF) / 255.0,
            alpha: alpha
        )
    }
}

private struct LinkInfo: Codable {
    let url: String
    let size: Int64?
    let name: String?
    let sha256: String?
}

private final class ProgressBarView: UIView {
    private let fillView = UIView()
    private var fillConstraint: NSLayoutConstraint?

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = UIColor(hex: 0xECE7FA)
        layer.cornerRadius = 6.5
        clipsToBounds = true
        fillView.translatesAutoresizingMaskIntoConstraints = false
        fillView.backgroundColor = UIColor(hex: 0x6847E5)
        fillView.layer.cornerRadius = 6.5
        addSubview(fillView)
        NSLayoutConstraint.activate([
            fillView.leadingAnchor.constraint(equalTo: leadingAnchor),
            fillView.topAnchor.constraint(equalTo: topAnchor),
            fillView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        setProgress(0)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func setProgress(_ value: CGFloat) {
        let clamped = max(0.0001, min(1.0, value))
        fillConstraint?.isActive = false
        fillConstraint = fillView.widthAnchor.constraint(equalTo: widthAnchor, multiplier: clamped)
        fillConstraint?.isActive = true
    }
}

private final class GradientView: UIView {
    override class var layerClass: AnyClass { CAGradientLayer.self }

    init(colors: [UIColor], start: CGPoint, end: CGPoint) {
        super.init(frame: .zero)
        guard let gradient = layer as? CAGradientLayer else { return }
        gradient.colors = colors.map { $0.cgColor }
        gradient.startPoint = start
        gradient.endPoint = end
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

private final class GradientButton: UIButton {
    private let gradient = CAGradientLayer()

    override init(frame: CGRect) {
        super.init(frame: frame)
        gradient.colors = [UIColor(hex: 0x7654F1).cgColor, UIColor(hex: 0x5A38DC).cgColor]
        gradient.startPoint = CGPoint(x: 0, y: 0.5)
        gradient.endPoint = CGPoint(x: 1, y: 0.5)
        layer.insertSublayer(gradient, at: 0)
        layer.cornerRadius = 11
        clipsToBounds = true
        setTitleColor(.white, for: .normal)
        titleLabel?.font = .systemFont(ofSize: 15.5, weight: .bold)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func layoutSubviews() {
        super.layoutSubviews()
        gradient.frame = bounds
    }

    override var isHighlighted: Bool {
        didSet { alpha = isHighlighted ? 0.82 : (isEnabled ? 1.0 : 0.7) }
    }

    override var isEnabled: Bool {
        didSet { alpha = isEnabled ? 1.0 : 0.7 }
    }
}

private final class PillLabel: UILabel {
    var insets = UIEdgeInsets(top: 3, left: 8, bottom: 3, right: 8)

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right, height: size.height + insets.top + insets.bottom)
    }
}

private enum StepMode {
    case pending, active, done
}

private final class StepView: UIView {
    let number: Int
    private let badge = UILabel()
    private let stateLabel = UILabel()

    init(number: Int, title: String) {
        self.number = number
        super.init(frame: .zero)

        badge.translatesAutoresizingMaskIntoConstraints = false
        badge.textAlignment = .center
        badge.font = .systemFont(ofSize: 11.5, weight: .semibold)
        badge.layer.cornerRadius = 10.5
        badge.layer.masksToBounds = true
        badge.layer.borderWidth = 1.2

        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 11.5, weight: .semibold)
        titleLabel.textColor = UIColor(hex: 0x75658F)
        titleLabel.adjustsFontSizeToFitWidth = true
        titleLabel.minimumScaleFactor = 0.72
        titleLabel.numberOfLines = 1

        stateLabel.font = .systemFont(ofSize: 10, weight: .regular)
        stateLabel.textColor = UIColor(hex: 0xA295BC)
        stateLabel.adjustsFontSizeToFitWidth = true
        stateLabel.minimumScaleFactor = 0.72
        stateLabel.numberOfLines = 1

        let textStack = UIStackView(arrangedSubviews: [titleLabel, stateLabel])
        textStack.axis = .vertical
        textStack.spacing = 1.5
        textStack.alignment = .leading

        let stack = UIStackView(arrangedSubviews: [badge, textStack])
        stack.axis = .horizontal
        stack.spacing = 6
        stack.alignment = .center
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)

        NSLayoutConstraint.activate([
            badge.widthAnchor.constraint(equalToConstant: 21),
            badge.heightAnchor.constraint(equalToConstant: 21),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor),
            stack.trailingAnchor.constraint(lessThanOrEqualTo: trailingAnchor),
            stack.topAnchor.constraint(equalTo: topAnchor),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
        set(mode: .pending, state: "等待中")
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    func set(mode: StepMode, state: String) {
        stateLabel.text = state
        switch mode {
        case .pending:
            badge.text = "\(number)"
            badge.textColor = UIColor(hex: 0x9B8DB8)
            badge.backgroundColor = .white
            badge.layer.borderColor = UIColor(hex: 0xD7CCEF).cgColor
            stateLabel.textColor = UIColor(hex: 0xA295BC)
        case .active:
            badge.text = "\(number)"
            badge.textColor = .white
            badge.backgroundColor = UIColor(hex: 0x6B4AE6)
            badge.layer.borderColor = UIColor(hex: 0x6B4AE6).cgColor
            stateLabel.textColor = UIColor(hex: 0x6B4AE6)
        case .done:
            badge.text = "✓"
            badge.textColor = .white
            badge.backgroundColor = UIColor(hex: 0x6B4AE6)
            badge.layer.borderColor = UIColor(hex: 0x6B4AE6).cgColor
            stateLabel.textColor = UIColor(hex: 0x7461A0)
        }
    }
}

final class DownloadViewController: UIViewController, URLSessionDownloadDelegate {
    private enum Phase {
        case idle, fetching, downloading, paused, finished, failed(String)
    }

    private let purple = UIColor(hex: 0x6B4AE6)
    private let purpleDeep = UIColor(hex: 0x5B3EDB)
    private let ink = UIColor(hex: 0x2D1A4E)
    private let textColor = UIColor(hex: 0x4A3B68)
    private let muted = UIColor(hex: 0x81739D)
    private let green = UIColor(hex: 0x2EA86B)

    private let linkEndpoints = [
        "http://47.96.76.191:17895/api/link?file=big",
        "https://b947f9efe82e36.app.lhr.life/api/link?file=big"
    ]

    private let statusLabel = UILabel()
    private let percentLabel = UILabel()
    private let leftMeta = UILabel()
    private let rightMeta = UILabel()
    private let progressBar = ProgressBarView()
    private let statusDot = UIView()
    private let fileMetaLabel = UILabel()
    private let mainButton = GradientButton(type: .system)
    private let secondaryButton = UIButton(type: .system)
    private let step1 = StepView(number: 1, title: "下载客户端")
    private let step2 = StepView(number: 2, title: "校验")
    private let step3 = StepView(number: 3, title: "自动解压")

    private var phase: Phase = .idle
    private var downloadSession: URLSession!
    private var downloadTask: URLSessionDownloadTask?
    private var delegateQueue = OperationQueue()

    private var fileName = "望月100.7z"
    private var expectedSize: Int64 = 15_562_966_502
    private var bytesWritten: Int64 = 0
    private var speedMBps: Double = 0
    private var lastSampleTime: CFTimeInterval = 0
    private var lastSampleBytes: Int64 = 0
    private var savedURL: URL?
    private var saveError: String?

    override var preferredStatusBarStyle: UIStatusBarStyle { .darkContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(hex: 0xF3F0FA)
        buildUI()

        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 24 * 60 * 60
        downloadSession = URLSession(configuration: config, delegate: self, delegateQueue: .main)

        phase = .idle
        updateUI()
    }

    // MARK: - UI

    private func buildUI() {
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.alwaysBounceVertical = true
        view.addSubview(scroll)

        let card = UIView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = .white
        card.layer.cornerRadius = 20
        card.layer.shadowColor = UIColor(hex: 0x3C236E, alpha: 0.18).cgColor
        card.layer.shadowOpacity = 1
        card.layer.shadowRadius = 24
        card.layer.shadowOffset = CGSize(width: 0, height: 12)
        scroll.addSubview(card)

        let content = UIStackView()
        content.translatesAutoresizingMaskIntoConstraints = false
        content.axis = .vertical
        content.alignment = .fill
        content.spacing = 18
        card.addSubview(content)

        NSLayoutConstraint.activate([
            scroll.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scroll.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            card.topAnchor.constraint(equalTo: scroll.contentLayoutGuide.topAnchor, constant: 10),
            card.leadingAnchor.constraint(equalTo: scroll.frameLayoutGuide.leadingAnchor, constant: 16),
            card.trailingAnchor.constraint(equalTo: scroll.frameLayoutGuide.trailingAnchor, constant: -16),
            card.bottomAnchor.constraint(equalTo: scroll.contentLayoutGuide.bottomAnchor, constant: -16),

            content.topAnchor.constraint(equalTo: card.topAnchor, constant: 20),
            content.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -20),
            content.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -20)
        ])

        content.addArrangedSubview(buildHeader())
        content.addArrangedSubview(buildSaveSection())
        content.addArrangedSubview(buildProgressSection())
        content.addArrangedSubview(buildStepsSection())
        content.addArrangedSubview(buildActionsSection())

        let foot = UILabel()
        let footText = "点击开始下载后从云盘直链下载，速度和进度均为实时数据；文件较大，请保持网络连接。下载完成后可在“文件”App 的“客户端下载器”中查看。"
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = 3.5
        foot.attributedText = NSAttributedString(string: footText, attributes: [
            .font: UIFont.systemFont(ofSize: 11.2, weight: .regular),
            .foregroundColor: UIColor(hex: 0x8A7DA5),
            .paragraphStyle: paragraph
        ])
        foot.numberOfLines = 0
        content.addArrangedSubview(foot)
    }

    private func buildHeader() -> UIView {
        let topRow = UIStackView()
        topRow.axis = .horizontal
        topRow.alignment = .center
        topRow.spacing = 7

        let mark = UIView()
        mark.translatesAutoresizingMaskIntoConstraints = false
        mark.backgroundColor = purple
        mark.layer.cornerRadius = 6
        let markIcon = UIImageView(image: UIImage(systemName: "arrow.down", withConfiguration: UIImage.SymbolConfiguration(pointSize: 10, weight: .bold)))
        markIcon.translatesAutoresizingMaskIntoConstraints = false
        markIcon.tintColor = .white
        markIcon.contentMode = .scaleAspectFit
        mark.addSubview(markIcon)
        NSLayoutConstraint.activate([
            mark.widthAnchor.constraint(equalToConstant: 20),
            mark.heightAnchor.constraint(equalToConstant: 20),
            markIcon.centerXAnchor.constraint(equalTo: mark.centerXAnchor),
            markIcon.centerYAnchor.constraint(equalTo: mark.centerYAnchor),
            markIcon.widthAnchor.constraint(equalToConstant: 11),
            markIcon.heightAnchor.constraint(equalToConstant: 11)
        ])

        let brand = UILabel()
        brand.text = "客户端下载器"
        brand.font = .systemFont(ofSize: 13, weight: .medium)
        brand.textColor = textColor

        let pill = PillLabel()
        pill.text = "真实下载"
        pill.font = .systemFont(ofSize: 10.5, weight: .medium)
        pill.textColor = UIColor(hex: 0x208454)
        pill.backgroundColor = UIColor(hex: 0x2EA86B, alpha: 0.09)
        pill.layer.cornerRadius = 9
        pill.layer.masksToBounds = true

        let spacer = UIView()
        topRow.addArrangedSubview(mark)
        topRow.addArrangedSubview(brand)
        topRow.addArrangedSubview(spacer)
        topRow.addArrangedSubview(pill)

        let title = UILabel()
        title.text = "客户端下载器"
        title.font = .systemFont(ofSize: 27, weight: .heavy)
        title.textColor = ink

        let subtitle = UILabel()
        subtitle.text = "校验"
        subtitle.font = .systemFont(ofSize: 13.5, weight: .regular)
        subtitle.textColor = muted

        let titleStack = UIStackView(arrangedSubviews: [title, subtitle])
        titleStack.axis = .vertical
        titleStack.alignment = .leading
        titleStack.spacing = 4

        let iconBg = GradientView(colors: [UIColor(hex: 0x8261F6), UIColor(hex: 0x5936D8)], start: CGPoint(x: 0, y: 0), end: CGPoint(x: 1, y: 1))
        iconBg.translatesAutoresizingMaskIntoConstraints = false
        iconBg.layer.cornerRadius = 19
        iconBg.layer.masksToBounds = true
        let icon = UIImageView(image: UIImage(systemName: "arrow.down.to.line", withConfiguration: UIImage.SymbolConfiguration(pointSize: 24, weight: .semibold)))
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.tintColor = .white
        icon.contentMode = .scaleAspectFit
        iconBg.addSubview(icon)

        NSLayoutConstraint.activate([
            iconBg.widthAnchor.constraint(equalToConstant: 58),
            iconBg.heightAnchor.constraint(equalToConstant: 58),
            icon.centerXAnchor.constraint(equalTo: iconBg.centerXAnchor),
            icon.centerYAnchor.constraint(equalTo: iconBg.centerYAnchor),
            icon.widthAnchor.constraint(equalToConstant: 28),
            icon.heightAnchor.constraint(equalToConstant: 28)
        ])

        let heroRow = UIStackView(arrangedSubviews: [titleStack, iconBg])
        heroRow.axis = .horizontal
        heroRow.alignment = .center
        heroRow.spacing = 12

        let stack = UIStackView(arrangedSubviews: [topRow, heroRow])
        stack.axis = .vertical
        stack.spacing = 10
        return stack
    }

    private func buildSaveSection() -> UIView {
        let label = UILabel()
        label.text = "保存到"
        label.font = .systemFont(ofSize: 13, weight: .medium)
        label.textColor = UIColor(hex: 0x5B4A7B)

        let box = UIView()
        box.translatesAutoresizingMaskIntoConstraints = false
        box.backgroundColor = UIColor(hex: 0xFBFAFF)
        box.layer.cornerRadius = 10
        box.layer.borderWidth = 1.2
        box.layer.borderColor = UIColor(hex: 0xDDD4F2).cgColor

        let path = UILabel()
        path.translatesAutoresizingMaskIntoConstraints = false
        path.text = "文件 App / 客户端下载器 / Downloads"
        path.font = .systemFont(ofSize: 13, weight: .medium)
        path.textColor = UIColor(hex: 0x35264F)
        path.adjustsFontSizeToFitWidth = true
        path.minimumScaleFactor = 0.8
        box.addSubview(path)
        NSLayoutConstraint.activate([
            box.heightAnchor.constraint(equalToConstant: 44),
            path.leadingAnchor.constraint(equalTo: box.leadingAnchor, constant: 12),
            path.trailingAnchor.constraint(equalTo: box.trailingAnchor, constant: -12),
            path.centerYAnchor.constraint(equalTo: box.centerYAnchor)
        ])

        fileMetaLabel.text = "文件：望月100.7z · 约 14.5 GB"
        fileMetaLabel.font = .systemFont(ofSize: 11.5, weight: .regular)
        fileMetaLabel.textColor = UIColor(hex: 0x9184AA)

        let stack = UIStackView(arrangedSubviews: [label, box, fileMetaLabel])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 8
        stack.setCustomSpacing(7, after: box)
        return stack
    }

    private func buildProgressSection() -> UIView {
        statusDot.translatesAutoresizingMaskIntoConstraints = false
        statusDot.backgroundColor = purple
        statusDot.layer.cornerRadius = 4.5
        NSLayoutConstraint.activate([
            statusDot.widthAnchor.constraint(equalToConstant: 9),
            statusDot.heightAnchor.constraint(equalToConstant: 9)
        ])

        statusLabel.font = .systemFont(ofSize: 14, weight: .semibold)
        statusLabel.textColor = UIColor(hex: 0x3A285B)
        statusLabel.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        percentLabel.font = .systemFont(ofSize: 21, weight: .heavy)
        percentLabel.textColor = purpleDeep
        percentLabel.textAlignment = .right
        percentLabel.setContentHuggingPriority(.required, for: .horizontal)
        percentLabel.setContentCompressionResistancePriority(.required, for: .horizontal)

        let headSpacer = UIView()
        let head = UIStackView(arrangedSubviews: [statusDot, statusLabel, headSpacer, percentLabel])
        head.axis = .horizontal
        head.alignment = .center
        head.spacing = 8

        progressBar.translatesAutoresizingMaskIntoConstraints = false
        progressBar.heightAnchor.constraint(equalToConstant: 13).isActive = true

        leftMeta.font = .systemFont(ofSize: 11.5, weight: .regular)
        leftMeta.textColor = UIColor(hex: 0x6E5D8B)
        leftMeta.adjustsFontSizeToFitWidth = true
        leftMeta.minimumScaleFactor = 0.72
        leftMeta.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)

        rightMeta.font = .systemFont(ofSize: 11.5, weight: .semibold)
        rightMeta.textColor = UIColor(hex: 0x5B4A7B)
        rightMeta.textAlignment = .right
        rightMeta.adjustsFontSizeToFitWidth = true
        rightMeta.minimumScaleFactor = 0.72
        rightMeta.setContentCompressionResistancePriority(.defaultHigh, for: .horizontal)

        let meta = UIStackView(arrangedSubviews: [leftMeta, rightMeta])
        meta.axis = .horizontal
        meta.alignment = .firstBaseline
        meta.spacing = 8

        let stack = UIStackView(arrangedSubviews: [head, progressBar, meta])
        stack.axis = .vertical
        stack.alignment = .fill
        stack.spacing = 11
        return stack
    }

    private func buildStepsSection() -> UIView {
        let card = UIView()
        card.translatesAutoresizingMaskIntoConstraints = false
        card.backgroundColor = UIColor(hex: 0xFAF8FF)
        card.layer.cornerRadius = 14
        card.layer.borderWidth = 1
        card.layer.borderColor = UIColor(hex: 0xEEE8FA).cgColor

        let steps = UIStackView(arrangedSubviews: [step1, step2, step3])
        steps.translatesAutoresizingMaskIntoConstraints = false
        steps.axis = .horizontal
        steps.alignment = .center
        steps.distribution = .fillEqually
        steps.spacing = 6
        card.addSubview(steps)
        NSLayoutConstraint.activate([
            steps.topAnchor.constraint(equalTo: card.topAnchor, constant: 12),
            steps.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -12),
            steps.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 10),
            steps.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -10)
        ])
        return card
    }

    private var actionsSection: UIStackView!

    private func buildActionsSection() -> UIView {
        mainButton.translatesAutoresizingMaskIntoConstraints = false
        mainButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
        mainButton.addTarget(self, action: #selector(mainTapped), for: .touchUpInside)

        secondaryButton.translatesAutoresizingMaskIntoConstraints = false
        secondaryButton.heightAnchor.constraint(equalToConstant: 48).isActive = true
        secondaryButton.setTitle("打开保存位置", for: .normal)
        secondaryButton.setTitleColor(purpleDeep, for: .normal)
        secondaryButton.titleLabel?.font = .systemFont(ofSize: 13, weight: .medium)
        secondaryButton.backgroundColor = .white
        secondaryButton.layer.cornerRadius = 11
        secondaryButton.layer.borderWidth = 1.3
        secondaryButton.layer.borderColor = UIColor(hex: 0xC9BCEA).cgColor
        secondaryButton.widthAnchor.constraint(equalToConstant: 118).isActive = true
        secondaryButton.addTarget(self, action: #selector(openLocationTapped), for: .touchUpInside)

        let actions = UIStackView(arrangedSubviews: [mainButton, secondaryButton])
        actions.axis = .horizontal
        actions.alignment = .fill
        actions.spacing = 10
        actionsSection = actions
        return actions
    }

    // MARK: - State

    private func startFlow() {
        phase = .fetching
        updateUI()
        fetchLink(index: 0)
    }

    private func fetchLink(index: Int) {
        guard index < linkEndpoints.count else {
            fail("获取下载地址失败，请检查网络后重试")
            return
        }
        guard let url = URL(string: linkEndpoints[index]) else {
            fetchLink(index: index + 1)
            return
        }
        let config = URLSessionConfiguration.ephemeral
        config.timeoutIntervalForRequest = 4.5
        config.timeoutIntervalForResource = 8
        config.requestCachePolicy = .reloadIgnoringLocalCacheData
        let session = URLSession(configuration: config)
        var request = URLRequest(url: url)
        request.timeoutInterval = 4.5
        request.cachePolicy = .reloadIgnoringLocalCacheData
        session.dataTask(with: request) { [weak self] data, response, _ in
            guard let self = self else { return }
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if status == 200, let data = data, let info = try? JSONDecoder().decode(LinkInfo.self, from: data), !info.url.isEmpty {
                DispatchQueue.main.async {
                    session.invalidateAndCancel()
                    self.beginDownload(info)
                }
            } else {
                session.invalidateAndCancel()
                DispatchQueue.main.async { self.fetchLink(index: index + 1) }
            }
        }.resume()
    }

    private func beginDownload(_ info: LinkInfo) {
        guard let url = URL(string: info.url) else {
            fail("下载地址无效")
            return
        }
        if let name = info.name, !name.isEmpty { fileName = name }
        if let size = info.size, size > 0 { expectedSize = size }
        fileMetaLabel.text = "文件：\(fileName) · 约 \(formatGB(Double(expectedSize)))"

        bytesWritten = 0
        speedMBps = 0
        lastSampleTime = 0
        lastSampleBytes = 0
        savedURL = nil
        saveError = nil
        phase = .downloading
        updateUI()

        var request = URLRequest(url: url)
        request.timeoutInterval = 3600
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let task = downloadSession.downloadTask(with: request)
        downloadTask = task
        task.resume()
    }

    private func fail(_ message: String) {
        phase = .failed(message)
        updateUI()
    }

    private func updateUI() {
        switch phase {
        case .idle:
            statusLabel.text = "准备下载"
            statusDot.backgroundColor = purple
            percentLabel.text = "0%"
            progressBar.setProgress(0)
            leftMeta.text = "文件：\(fileName) · 约 \(formatGB(Double(expectedSize)))"
            rightMeta.text = "点击“开始下载”测真实速度"
            mainButton.isEnabled = true
            mainButton.setTitle("开始下载", for: .normal)
            step1.set(mode: .active, state: "等待开始")
            step2.set(mode: .pending, state: "等待中")
            step3.set(mode: .pending, state: "等待中")

        case .fetching:
            statusLabel.text = "正在获取下载地址"
            statusDot.backgroundColor = purple
            rightMeta.text = "连接云盘..."
            mainButton.isEnabled = false
            mainButton.setTitle("处理中...", for: .normal)

        case .downloading:
            statusLabel.text = "正在下载客户端文件"
            statusDot.backgroundColor = purple
            mainButton.isEnabled = true
            mainButton.setTitle("暂停下载", for: .normal)
            step1.set(mode: .active, state: "进行中")
            step2.set(mode: .pending, state: "等待中")
            step3.set(mode: .pending, state: "等待中")
            updateProgressUI()

        case .paused:
            statusLabel.text = "已暂停下载"
            statusDot.backgroundColor = UIColor(hex: 0xA295BC)
            mainButton.isEnabled = true
            mainButton.setTitle("继续下载", for: .normal)
            rightMeta.text = "已暂停"
            step1.set(mode: .active, state: "已暂停")
            step2.set(mode: .pending, state: "等待中")
            step3.set(mode: .pending, state: "等待中")

        case .finished:
            statusLabel.text = "下载完成"
            statusDot.backgroundColor = green
            percentLabel.text = "100%"
            progressBar.setProgress(1)
            leftMeta.text = "已下载 \(formatGB(Double(expectedSize))) / \(formatGB(Double(expectedSize)))"
            rightMeta.text = "文件已保存"
            mainButton.isEnabled = true
            mainButton.setTitle("重新下载", for: .normal)
            step1.set(mode: .done, state: "已完成")
            step2.set(mode: .done, state: "已完成")
            step3.set(mode: .done, state: "请手动解压")

        case .failed(let message):
            statusLabel.text = "下载失败"
            statusDot.backgroundColor = UIColor(hex: 0xA295BC)
            leftMeta.text = message
            rightMeta.text = "点“重新下载”再试"
            mainButton.isEnabled = true
            mainButton.setTitle("重新下载", for: .normal)
            step1.set(mode: .active, state: "已中止")
            step2.set(mode: .pending, state: "等待中")
            step3.set(mode: .pending, state: "等待中")
        }
    }

    private func updateProgressUI() {
        let total = max(expectedSize, 1)
        let fraction = min(1.0, max(0.0, Double(bytesWritten) / Double(total)))
        progressBar.setProgress(CGFloat(fraction))
        percentLabel.text = "\(Int(fraction * 100))%"
        leftMeta.text = "已下载 \(formatGB(Double(bytesWritten))) / \(formatGB(Double(total)))"
        if case .downloading = phase, speedMBps > 0.01 {
            let remain = Double(max(0, total - bytesWritten)) / 1_048_576.0 / speedMBps
            rightMeta.text = String(format: "%.1f MB/s", speedMBps) + " · 剩余约 " + formatRemaining(remain)
        }
    }

    private func formatGB(_ bytes: Double) -> String {
        String(format: "%.2f GB", bytes / 1_073_741_824.0)
    }

    private func formatRemaining(_ seconds: Double) -> String {
        let total = max(0, Int(ceil(seconds)))
        let h = total / 3600
        let m = (total % 3600) / 60
        let s = total % 60
        if h > 0 { return String(format: "%d:%02d:%02d", h, m, s) }
        return String(format: "%02d:%02d", m, s)
    }

    // MARK: - Actions

    @objc private func mainTapped() {
        switch phase {
        case .idle, .failed:
            startFlow()
        case .downloading:
            phase = .paused
            downloadTask?.suspend()
            updateUI()
        case .paused:
            lastSampleTime = 0
            lastSampleBytes = bytesWritten
            phase = .downloading
            downloadTask?.resume()
            updateUI()
        case .finished:
            startFlow()
        case .fetching:
            break
        }
    }

    @objc private func openLocationTapped() {
        let message = "文件保存在：\n文件 App → 我的 iPhone → 客户端下载器 → Downloads\n\n文件名：\(fileName)"
        let alert = UIAlertController(title: "保存位置", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "好", style: .default))
        present(alert, animated: true)
    }

    // MARK: - URLSessionDownloadDelegate

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didWriteData bytesWritten: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {
        guard case .downloading = phase else { return }
        self.bytesWritten = totalBytesWritten
        if totalBytesExpectedToWrite > 0 {
            expectedSize = totalBytesExpectedToWrite
        }
        let now = CFAbsoluteTimeGetCurrent()
        if lastSampleTime == 0 {
            lastSampleTime = now
            lastSampleBytes = totalBytesWritten
        } else {
            let elapsed = now - lastSampleTime
            if elapsed >= 0.5 {
                let instant = Double(max(0, totalBytesWritten - lastSampleBytes)) / 1_048_576.0 / elapsed
                if speedMBps > 0.01 {
                    speedMBps = speedMBps * 0.55 + instant * 0.45
                } else {
                    speedMBps = instant
                }
                lastSampleTime = now
                lastSampleBytes = totalBytesWritten
            }
        }
        updateProgressUI()
    }

    func urlSession(_ session: URLSession, downloadTask: URLSessionDownloadTask, didFinishDownloadingTo location: URL) {
        let fm = FileManager.default
        guard let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first else {
            saveError = "无法访问本地存储"
            return
        }
        let dir = docs.appendingPathComponent("Downloads", isDirectory: true)
        do {
            try fm.createDirectory(at: dir, withIntermediateDirectories: true, attributes: nil)
            let dest = dir.appendingPathComponent(fileName)
            if fm.fileExists(atPath: dest.path) {
                try fm.removeItem(at: dest)
            }
            try fm.moveItem(at: location, to: dest)
            savedURL = dest
        } catch {
            saveError = error.localizedDescription
        }
    }

    func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
        if let error = error {
            let ns = error as NSError
            if ns.domain == NSURLErrorDomain && ns.code == NSURLErrorCancelled {
                return
            }
            fail("下载失败：\(error.localizedDescription)")
            return
        }
        if let saveError = saveError {
            fail("保存失败：\(saveError)")
            return
        }
        guard savedURL != nil else {
            fail("下载未完成，请重试")
            return
        }
        bytesWritten = expectedSize
        phase = .finished
        updateUI()
    }
}