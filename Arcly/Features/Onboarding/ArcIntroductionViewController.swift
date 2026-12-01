import UIKit

/// "Introduction to Arcly" from Settings: the welcome pages again, read-only. It is kept apart from
/// the first-launch setup so that looking back can never change the profile, schedule or data.
final class ArcIntroductionViewController: UIViewController {
    var onClose: (() -> Void)?

    private let pageViewController = UIPageViewController(transitionStyle: .scroll, navigationOrientation: .horizontal)
    private let pages: [ArcOnboardingPageController]
    private let pageControl = UIPageControl()
    private let primaryButton = ArcButton(style: .primary)
    private let closeButton = UIButton(type: .system)

    init(fastingProtocol: ArcProtocol) {
        let overview = ArcOnboardingOverviewView()
        overview.configure(with: ArcOnboardingViewModel.example(for: fastingProtocol))
        pages = [
            ArcOnboardingPageController(step: .welcome, content: ArcOnboardingWelcomeView()),
            ArcOnboardingPageController(step: .overview, content: overview)
        ]
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = ArcColor.background

        var closeConfiguration = UIButton.Configuration.plain()
        closeConfiguration.image = UIImage(systemName: "xmark")
        closeConfiguration.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .headline)
        closeConfiguration.baseForegroundColor = ArcColor.textSecondary
        closeButton.configuration = closeConfiguration
        closeButton.accessibilityLabel = String(localized: "Close")
        closeButton.addAction(UIAction { [weak self] _ in self?.onClose?() }, for: .primaryActionTriggered)

        pageViewController.dataSource = self
        pageViewController.delegate = self
        pageViewController.setViewControllers([pages[0]], direction: .forward, animated: false)
        addChild(pageViewController)

        pageControl.numberOfPages = pages.count
        pageControl.currentPageIndicatorTintColor = ArcColor.accent
        pageControl.pageIndicatorTintColor = ArcColor.textTertiary
        pageControl.isUserInteractionEnabled = false

        primaryButton.addAction(UIAction { [weak self] _ in self?.primaryTapped() }, for: .primaryActionTriggered)

        let bottom = UIStackView(arrangedSubviews: [pageControl, primaryButton])
        bottom.axis = .vertical
        bottom.spacing = ArcSpacing.m

        for subview: UIView in [closeButton, pageViewController.view, bottom].compactMap({ $0 }) {
            subview.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(subview)
        }
        pageViewController.didMove(toParent: self)

        NSLayoutConstraint.activate([
            closeButton.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: ArcSpacing.xs),
            closeButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -ArcSpacing.s),
            closeButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 44),
            closeButton.heightAnchor.constraint(greaterThanOrEqualToConstant: 44),

            pageViewController.view.topAnchor.constraint(equalTo: closeButton.bottomAnchor),
            pageViewController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            pageViewController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            pageViewController.view.bottomAnchor.constraint(equalTo: bottom.topAnchor, constant: -ArcSpacing.s),

            bottom.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: ArcSpacing.l),
            bottom.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -ArcSpacing.l),
            bottom.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -ArcSpacing.s)
        ])
        updateControls()
    }

    private var currentIndex: Int {
        pageViewController.viewControllers?.first.flatMap { page in pages.firstIndex { $0 === page } } ?? 0
    }

    private func primaryTapped() {
        let next = currentIndex + 1
        guard pages.indices.contains(next) else {
            onClose?()
            return
        }
        pageViewController.setViewControllers([pages[next]], direction: .forward, animated: !UIAccessibility.isReduceMotionEnabled)
        updateControls()
        UIAccessibility.post(notification: .screenChanged, argument: pages[next].view)
    }

    private func updateControls() {
        pageControl.currentPage = currentIndex
        primaryButton.text = currentIndex == pages.count - 1 ? String(localized: "Close") : String(localized: "Next")
    }
}

extension ArcIntroductionViewController: UIPageViewControllerDataSource, UIPageViewControllerDelegate {
    func pageViewController(_ pageViewController: UIPageViewController, viewControllerBefore viewController: UIViewController) -> UIViewController? {
        guard let index = pages.firstIndex(where: { $0 === viewController }), index > 0 else { return nil }
        return pages[index - 1]
    }

    func pageViewController(_ pageViewController: UIPageViewController, viewControllerAfter viewController: UIViewController) -> UIViewController? {
        guard let index = pages.firstIndex(where: { $0 === viewController }), index + 1 < pages.count else { return nil }
        return pages[index + 1]
    }

    func pageViewController(
        _ pageViewController: UIPageViewController,
        didFinishAnimating finished: Bool,
        previousViewControllers: [UIViewController],
        transitionCompleted completed: Bool
    ) {
        guard completed else { return }
        updateControls()
    }
}
