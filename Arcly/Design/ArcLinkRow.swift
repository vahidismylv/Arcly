import UIKit

/// "[icon] Title ..... value ›": a row that opens something. Used in grouped cards.
final class ArcLinkRow: UIControl {
    var title: String? {
        didSet {
            titleLabel.text = title
            accessibilityLabel = title
        }
    }

    var value: String? {
        didSet {
            valueLabel.text = value
            valueLabel.isHidden = value == nil
            accessibilityValue = value
        }
    }

    private let iconView = UIImageView()
    private let titleLabel = UILabel()
    private let valueLabel = UILabel()

    override var isHighlighted: Bool {
        didSet { backgroundColor = isHighlighted ? ArcColor.surfaceElevated : .clear }
    }

    init(title: String, symbolName: String?, tint: UIColor = ArcColor.textPrimary, iconTint: UIColor = ArcColor.textSecondary) {
        super.init(frame: .zero)

        iconView.image = symbolName.flatMap { UIImage(systemName: $0) }
        iconView.tintColor = iconTint
        iconView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body, scale: .large)
        iconView.contentMode = .center
        iconView.isHidden = symbolName == nil
        iconView.translatesAutoresizingMaskIntoConstraints = false
        iconView.widthAnchor.constraint(equalToConstant: 28).isActive = true

        titleLabel.font = ArcFont.text(.body)
        titleLabel.textColor = tint
        valueLabel.font = ArcFont.text(.body)
        valueLabel.textColor = ArcColor.textSecondary
        valueLabel.textAlignment = .right
        valueLabel.isHidden = true
        for label in [titleLabel, valueLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }
        valueLabel.setContentHuggingPriority(.required, for: .horizontal)

        let chevron = UIImageView(image: UIImage(systemName: "chevron.right"))
        chevron.tintColor = ArcColor.textTertiary
        chevron.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .footnote, scale: .medium)
        chevron.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [iconView, titleLabel, valueLabel, chevron])
        row.alignment = .center
        row.spacing = ArcSpacing.m - 4
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.m - 2),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ArcSpacing.m),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -(ArcSpacing.m - 2)),
            heightAnchor.constraint(greaterThanOrEqualToConstant: 48)
        ])

        self.title = title
        titleLabel.text = title
        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityTraits = .button
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
}

extension ArcCardView {
    /// Stacks rows in one card with inset hairlines between them. Each hairline belongs to the row
    /// below it, so hiding a row hides its line too.
    static func grouped(_ rows: [UIView]) -> ArcCardView {
        let stack = UIStackView(arrangedSubviews: rows)
        stack.axis = .vertical
        for row in rows.dropFirst() {
            let separator = ArcSeparatorView()
            separator.translatesAutoresizingMaskIntoConstraints = false
            row.addSubview(separator)
            NSLayoutConstraint.activate([
                separator.topAnchor.constraint(equalTo: row.topAnchor),
                separator.leadingAnchor.constraint(equalTo: row.leadingAnchor, constant: ArcSpacing.m),
                separator.trailingAnchor.constraint(equalTo: row.trailingAnchor)
            ])
        }
        return ArcCardView(content: stack, insets: .uniform(0))
    }
}
