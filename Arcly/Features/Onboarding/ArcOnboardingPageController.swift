import UIKit

/// Hosts one onboarding page. The content fills the screen at regular sizes and scrolls when large text needs more room.
final class ArcOnboardingPageController: UIViewController {
    let step: ArcOnboardingViewModel.Step
    private let content: UIView

    init(step: ArcOnboardingViewModel.Step, content: UIView) {
        self.step = step
        self.content = content
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .clear

        let scrollView = UIScrollView()
        scrollView.alwaysBounceVertical = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        content.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(content)

        let guide = scrollView.contentLayoutGuide
        let frame = scrollView.frameLayoutGuide
        let fillHeight = guide.heightAnchor.constraint(equalTo: frame.heightAnchor)
        fillHeight.priority = .defaultLow

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            guide.widthAnchor.constraint(equalTo: frame.widthAnchor),
            guide.heightAnchor.constraint(greaterThanOrEqualTo: frame.heightAnchor),
            fillHeight,

            content.topAnchor.constraint(equalTo: guide.topAnchor),
            content.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            content.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            content.bottomAnchor.constraint(equalTo: guide.bottomAnchor)
        ])
    }
}

/// Shared label styles for the onboarding pages.
enum ArcOnboardingText {
    static func eyebrow(_ text: String) -> UILabel {
        let label = makeLabel(font: ArcFont.text(.footnote, weight: .semibold), color: ArcColor.accent)
        label.attributedText = NSAttributedString(string: text.uppercased(), attributes: [.kern: 2.4])
        return label
    }

    static func title(_ text: String) -> UILabel {
        let label = makeLabel(font: ArcFont.text(.largeTitle, weight: .bold), color: ArcColor.textPrimary)
        label.text = text
        label.accessibilityTraits = .header
        return label
    }

    static func body(_ text: String) -> UILabel {
        let label = makeLabel(font: ArcFont.text(.body), color: ArcColor.textSecondary)
        label.text = text
        return label
    }

    private static func makeLabel(font: UIFont, color: UIColor) -> UILabel {
        let label = UILabel()
        label.font = font
        label.textColor = color
        label.numberOfLines = 0
        label.adjustsFontForContentSizeCategory = true
        return label
    }
}
