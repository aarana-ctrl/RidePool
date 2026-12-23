// Components.swift – RidePool
// Shared UI — white card islands, soft matte palette.

import SwiftUI

// MARK: - Avatar

struct RPAvatar: View {
    let name: String
    let uid: String
    var size: CGFloat = 40

    private static let palette: [Color] = [
        Color(red: 0.44, green: 0.60, blue: 0.80),
        Color(red: 0.54, green: 0.50, blue: 0.80),
        Color(red: 0.78, green: 0.45, blue: 0.52),
        Color(red: 0.36, green: 0.67, blue: 0.52),
        Color(red: 0.80, green: 0.54, blue: 0.42),
    ]
    // Not hashValue: that changes on every launch.
    private var color: Color { Self.palette[uid.utf8.reduce(0) { $0 + Int($1) } % Self.palette.count] }
    private var initials: String { name.split(separator: " ").prefix(2).compactMap(\.first).map(String.init).joined() }

    var body: some View {
        ZStack {
            Circle().fill(color)
            Text(initials)
                .font(.system(size: size * 0.36, weight: .bold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

extension RPAvatar {
    init(user: RPUser, size: CGFloat = 40) { self.init(name: user.name, uid: user.uid, size: size) }
}

// MARK: - Tag Badge

struct TagBadge: View {
    let tag: String

    var body: some View {
        Text(tag)
            .font(.system(size: 11, weight: .medium))
            .foregroundColor(tag.tagColor)
            .padding(.horizontal, 9)
            .padding(.vertical, 4)
            .background(tag.tagColor.opacity(0.10))
            .clipShape(Capsule())
    }
}

// MARK: - Status Badge

struct StatusBadge: View {
    let status: RequestStatus

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(status.rawValue.capitalized)
                .font(.system(size: 12, weight: .medium))
        }
        .foregroundColor(dotColor)
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(dotColor.opacity(0.08))
        .clipShape(Capsule())
    }

    private var dotColor: Color {
        switch status {
        case .pending:  return Color(red: 0.80, green: 0.54, blue: 0.20) // warm amber
        case .accepted: return Color.rpEmerald
        case .declined: return Color.rpRose
        }
    }
}

// MARK: - Event Card (compact — create preview / search)

struct EventCardView: View {
    let event: RPEvent

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Top color strip using matte color
            event.colorTheme.matteColor.frame(height: 4)

            VStack(alignment: .leading, spacing: 8) {
                Text(event.name)
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(2)

                HStack(spacing: 4) {
                    Image(systemName: "calendar")
                        .font(.system(size: 11))
                    Text(event.formattedDate)
                        .font(.system(size: 12))
                }
                .foregroundColor(Color(.secondaryLabel))

                HStack(spacing: 6) {
                    ForEach(event.tags.prefix(3), id: \.self) { TagBadge(tag: $0) }
                }
            }
            .padding(12)
        }
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .cardShadow()
    }
}

// MARK: - Event List Row (search results)

struct EventListRow: View {
    let event: RPEvent

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(event.colorTheme.matteColor)
                    .frame(width: 44, height: 44)
                Image(systemName: "calendar")
                    .font(.system(size: 17, weight: .medium))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(event.name)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(Color(.label))
                    .lineLimit(1)
                HStack(spacing: 6) {
                    Text(event.formattedDate)
                    Text("·")
                    Text(event.location).lineLimit(1)
                }
                .font(.system(size: 12))
                .foregroundColor(Color(.secondaryLabel))
            }

            Spacer()

            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(Color(.quaternaryLabel))
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 13)
        .background(Color.rpSurface)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .cardShadow()
    }
}

// MARK: - Driver Offer Card

struct DriverOfferCard: View {
    let offer: RideOffer
    var onRequest: () -> Void
    var alreadyRequested: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Driver info
            HStack(spacing: 12) {
                RPAvatar(name: offer.driverName, uid: offer.driverUid, size: 42)
                VStack(alignment: .leading, spacing: 3) {
                    Text(offer.driverName)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(Color(.label))
                    Text("\(offer.seatsAvailable) of \(offer.totalSeats) seats available")
                        .font(.system(size: 12))
                        .foregroundColor(Color(.secondaryLabel))
                }
                Spacer()
            }

            // Seat fill bar
            ProgressView(value: Double(offer.totalSeats - offer.seatsAvailable),
                         total: Double(max(1, offer.totalSeats)))
                .progressViewStyle(.linear)
                .tint(Color.rpPrimary)

            if !offer.notes.isEmpty {
                Text("\"\(offer.notes)\"")
                    .font(.system(size: 13))
                    .italic()
                    .foregroundColor(Color(.secondaryLabel))
            }

            // Action button
            if alreadyRequested {
                Label("Request Sent", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(.rpEmerald)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Color.rpEmerald.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
            } else {
                Button(action: onRequest) {
                    Text(offer.seatsAvailable > 0 ? "Request a Ride" : "Full")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(offer.seatsAvailable > 0 ? .white : Color(.secondaryLabel))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                        .background(offer.seatsAvailable > 0 ? Color.rpPrimary : Color(.systemFill))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .disabled(offer.seatsAvailable == 0)
            }
        }
        .rpCard()
    }
}

// MARK: - Credits Badge

struct CreditsBadge: View {
    let amount: Int

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "star.fill")
                .font(.system(size: 10))
            Text("\(amount)")
                .font(.system(size: 12, weight: .semibold))
        }
        .foregroundColor(.rpPrimary)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(Color.rpPrimaryTint)
        .clipShape(Capsule())
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionLabel: String = "See all"

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 17, weight: .semibold))
                .foregroundColor(Color(.label))
            Spacer()
            if let action {
                Button(actionLabel, action: action)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.rpPrimary)
            }
        }
    }
}

// MARK: - Empty State

struct EmptyStateView: View {
    let emoji: String
    let title: String
    let subtitle: String
    var action: (() -> Void)? = nil
    var actionLabel: String = ""

    var body: some View {
        VStack(spacing: 10) {
            Text(emoji).font(.system(size: 36))
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(Color(.label))
            Text(subtitle)
                .font(.system(size: 13))
                .foregroundColor(Color(.secondaryLabel))
                .multilineTextAlignment(.center)
            if let action {
                Button(actionLabel, action: action)
                    .buttonStyle(RPButtonStyle())
                    .padding(.top, 6)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(28)
    }
}
