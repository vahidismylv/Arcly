import UIKit

/// A peach circle with the first letter of the name, or a person symbol while there is no name.
final class ArcAvatarView: UIView {
    private let initialLabel = UILabel()
    private let symbolView = UIImageView(image: UIImage(systemName: "person.fill"))
    private let diameter: CGFloat

    init(diameter: CGFloat) {
        self.diameter = diameter
        super.init(frame: .zero)
        backgroundColor = ArcColor.accent
        layer.cornerRadius = diameter / 2
        layer.cornerCurve = .continuous

        initialLabel.font = UIFont.systemFont(ofSize: diameter * 0.44, weight: .semibold)
        initialLabel.textColor = ArcColor.onAccent
        initialLabel.textAlignment = .center

        symbolView.tintColor = ArcColor.onAccent
        symbolView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: diameter * 0.4, weight: .medium)
        symbolView.contentMode = .center

        for view in [initialLabel, symbolView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.centerXAnchor.constraint(equalTo: centerXAnchor),
                view.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
        }
        // Purely decorative: the name itself is always shown or read next to it.
        isAccessibilityElement = false
        setInitial(nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override var intrinsicContentSize: CGSize {
        CGSize(width: diameter, height: diameter)
    }

    func setInitial(_ initial: String?) {
        initialLabel.text = initial
        initialLabel.isHidden = initial == nil
        symbolView.isHidden = initial != nil
    }
}
