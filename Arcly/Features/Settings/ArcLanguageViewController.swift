import UIKit

final class ArcLanguageViewController: UIViewController {
    private let viewModel: ArcLanguageViewModel
    private var rows: [ArcRhythmOptionRow] = []

    init(viewModel: ArcLanguageViewModel) {
        self.viewModel = viewModel
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = String(localized: "Language")
        view.backgroundColor = ArcColor.background

        rows = viewModel.options.map { option in
            let row = ArcRhythmOptionRow(title: option.title, subtitle: option.subtitle ?? "")
            row.addAction(UIAction { [weak self] _ in
                self?.viewModel.select(option)
                self?.updateSelection()
            }, for: .touchUpInside)
            return row
        }
        updateSelection()

        let note = UILabel()
        note.text = String(localized: "The new language applies the next time you open Arcly.")
        note.font = ArcFont.text(.footnote)
        note.textColor = ArcColor.textSecondary
        note.numberOfLines = 0
        note.adjustsFontForContentSizeCategory = true

        let stack = UIStackView(arrangedSubviews: rows + [note])
        stack.axis = .vertical
        stack.spacing = ArcSpacing.s + 2
        if let last = rows.last {
            stack.setCustomSpacing(ArcSpacing.m, after: last)
        }

        let scrollView = UIScrollView()
        scrollView.showsVerticalScrollIndicator = false
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scrollView)
        scrollView.addSubview(stack)
        let guide = scrollView.contentLayoutGuide
        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),
            guide.widthAnchor.constraint(equalTo: scrollView.frameLayoutGuide.widthAnchor),
            stack.topAnchor.constraint(equalTo: guide.topAnchor, constant: ArcSpacing.m),
            stack.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: ArcSpacing.m),
            stack.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -ArcSpacing.m),
            stack.bottomAnchor.constraint(equalTo: guide.bottomAnchor, constant: -ArcSpacing.l)
        ])

        viewModel.onRestartNeeded = { [weak self] in self?.showRestartNote() }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    private func updateSelection() {
        for (row, option) in zip(rows, viewModel.options) {
            row.isSelected = option.code == viewModel.selectedCode
        }
    }

    // iOS only switches an app's language at launch, so the user is told plainly instead of the app quitting itself.
    private func showRestartNote() {
        let alert = UIAlertController(
            title: String(localized: "Language saved"),
            message: String(localized: "Close Arcly and open it again to see the new language."),
            preferredStyle: .alert
        )
        alert.addAction(UIAlertAction(title: String(localized: "OK"), style: .default))
        present(alert, animated: true)
    }
}
