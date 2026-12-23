#!/bin/sh
# Exercise the serializer used by both receipt posts and subscriber sync on upgrade.
set -eu
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cat > "$work/main.swift" <<'SWIFT'
import Foundation
let stored = ["$attConsentStatus", "$idfa", "$idfv", "$ip", "$deviceVersion", "$unknown", "$email", "favorite"]
let attrs = Dictionary(uniqueKeysWithValues: stored.map { ($0, SubscriberAttribute(withKey: $0, value: "test")) })
let restored = try JSONDecoder().decode(SubscriberAttribute.Dictionary.self, from: JSONEncoder().encode(attrs))
let request = SubscriberAttribute.map(subscriberAttributes: restored)
precondition(Set(request.keys) == Set(["$email", "favorite"]))
precondition(request["favorite"]?["value"] as? String == "test")
print("Cached attribution and consent excluded, custom and contact fields preserved")
SWIFT
xcrun swiftc -D MATECLUB_DISABLE_AD_ATTRIBUTION \
    Sources/SubscriberAttributes/SubscriberAttribute.swift \
    Sources/SubscriberAttributes/ReservedSubscriberAttributes.swift \
    Sources/Misc/DateAndTime/DateProvider.swift \
    Sources/FoundationExtensions/Date+Extensions.swift \
    "$work/main.swift" -o "$work/check"
"$work/check"
