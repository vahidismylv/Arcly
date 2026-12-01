import UIKit

/// A peach circle with the user's photo, the first letter of the name, or a person symbol.
final class ArcAvatarView: UIView {
    private let initialLabel = UILabel()
    private let symbolView = UIImageView(image: UIImage(systemName: "person.fill"))
    private let photoView = UIImageView()
    private let diameter: CGFloat

    init(diameter: CGFloat) {
        self.diameter = diameter
        super.init(frame: .zero)
        backgroundColor = ArcColor.accent
        layer.cornerRadius = diameter / 2
        layer.cornerCurve = .continuous
        clipsToBounds = true

        initialLabel.font = UIFont.systemFont(ofSize: diameter * 0.44, weight: .semibold)
        initialLabel.textColor = ArcColor.onAccent
        initialLabel.textAlignment = .center

        symbolView.tintColor = ArcColor.onAccent
        symbolView.preferredSymbolConfiguration = UIImage.SymbolConfiguration(pointSize: diameter * 0.4, weight: .medium)
        symbolView.contentMode = .center

        photoView.contentMode = .scaleAspectFill
        photoView.isHidden = true

        for view in [initialLabel, symbolView] {
            view.translatesAutoresizingMaskIntoConstraints = false
            addSubview(view)
            NSLayoutConstraint.activate([
                view.centerXAnchor.constraint(equalTo: centerXAnchor),
                view.centerYAnchor.constraint(equalTo: centerYAnchor)
            ])
        }
        photoView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(photoView)
        // A fixed size, so a large photo can't push the circle out to its own dimensions.
        translatesAutoresizingMaskIntoConstraints = false
        photoView.setContentCompressionResistancePriority(.init(1), for: .horizontal)
        photoView.setContentCompressionResistancePriority(.init(1), for: .vertical)
        NSLayoutConstraint.activate([
            widthAnchor.constraint(equalToConstant: diameter),
            heightAnchor.constraint(equalToConstant: diameter),
            photoView.topAnchor.constraint(equalTo: topAnchor),
            photoView.leadingAnchor.constraint(equalTo: leadingAnchor),
            photoView.trailingAnchor.constraint(equalTo: trailingAnchor),
            photoView.bottomAnchor.constraint(equalTo: bottomAnchor)
        ])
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

    /// A photo covers the initial; without one the initial or symbol shows again.
    func setPhoto(_ data: Data?) {
        photoView.image = data.flatMap(UIImage.init(data:))
        photoView.isHidden = photoView.image == nil
    }

    /// Crops the picked image to a centred square and shrinks it, so the stored file stays small.
    static func photoData(from image: UIImage, side: CGFloat = 512) -> Data? {
        let shortest = min(image.size.width, image.size.height)
        guard shortest > 0 else { return nil }
        let scale = side / shortest
        let drawn = CGSize(width: image.size.width * scale, height: image.size.height * scale)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format)
        return renderer.jpegData(withCompressionQuality: 0.85) { _ in
            image.draw(in: CGRect(
                x: (side - drawn.width) / 2,
                y: (side - drawn.height) / 2,
                width: drawn.width,
                height: drawn.height
            ))
        }
    }
}
