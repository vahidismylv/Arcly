import UIKit

/// A selectable schedule in the onboarding list. The choice is shown with a radio mark, not by colour alone.
final class ArcRhythmOptionRow: UIControl {
    private let titleLabel = UILabel()
    private let subtitleLabel = UILabel()
    private let radioView = UIImageView()

    override var isSelected: Bool {
        didSet { updateAppearance() }
    }

    override var isHighlighted: Bool {
        didSet {
            guard isHighlighted != oldValue, !UIAccessibility.isReduceMotionEnabled else { return }
            UIView.animate(springDuration: 0.25, bounce: 0.3) {
                self.transform = self.isHighlighted ? CGAffineTransform(scaleX: 0.98, y: 0.98) : .identity
            }
        }
    }

    init(title: String, subtitle: String, symbolName: String? = nil) {
        super.init(frame: .zero)
        layer.cornerRadius = ArcRadius.card - 4
        layer.cornerCurve = .continuous

        titleLabel.text = title
        titleLabel.font = ArcFont.digits(size: 20, weight: .semibold, relativeTo: .title3)
        titleLabel.textColor = ArcColor.textPrimary
        subtitleLabel.text = subtitle
        subtitleLabel.font = ArcFont.text(.footnote)
        subtitleLabel.textColor = ArcColor.textSecondary
        for label in [titleLabel, subtitleLabel] {
            label.numberOfLines = 0
            label.adjustsFontForContentSizeCategory = true
        }

        radioView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title2)
        radioView.setContentHuggingPriority(.required, for: .horizontal)
        radioView.setContentCompressionResistancePriority(.required, for: .horizontal)

        let labels = UIStackView(arrangedSubviews: [titleLabel, subtitleLabel])
        labels.axis = .vertical
        labels.spacing = 2

        var leading: [UIView] = []
        if let symbolName {
            let icon = UIImageView(image: UIImage(systemName: symbolName))
            icon.tintColor = ArcColor.accent
            icon.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .title1, scale: .medium)
            icon.contentMode = .center
            icon.setContentHuggingPriority(.required, for: .horizontal)
            icon.isAccessibilityElement = false
            // A fixed slot keeps the titles aligned whatever the symbol's own width.
            icon.translatesAutoresizingMaskIntoConstraints = false
            icon.widthAnchor.constraint(equalToConstant: 40).isActive = true
            leading.append(icon)
        }
        let row = UIStackView(arrangedSubviews: leading + [labels, radioView])
        row.alignment = .center
        row.spacing = ArcSpacing.m
        row.isUserInteractionEnabled = false
        row.translatesAutoresizingMaskIntoConstraints = false
        addSubview(row)

        NSLayoutConstraint.activate([
            row.topAnchor.constraint(equalTo: topAnchor, constant: ArcSpacing.m - 4),
            row.leadingAnchor.constraint(equalTo: leadingAnchor, constant: ArcSpacing.m),
            row.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -ArcSpacing.m),
            row.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -(ArcSpacing.m - 4))
        ])

        isAccessibilityElement = true
        accessibilityLabel = title
        accessibilityValue = subtitle
        updateAppearance()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateAppearance() {
        backgroundColor = isSelected ? ArcColor.accentMuted : ArcColor.surface
        layer.borderWidth = isSelected ? 1.5 : ArcBorder.width
        layer.borderColor = (isSelected ? ArcColor.accent : ArcColor.border).cgColor
        radioView.image = UIImage(systemName: isSelected ? "checkmark.circle.fill" : "circle")
        radioView.tintColor = isSelected ? ArcColor.accent : ArcColor.textTertiary
        accessibilityTraits = isSelected ? [.button, .selected] : .button
    }
}
