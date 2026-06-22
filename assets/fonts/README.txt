# Optional bundled fonts.
#
# Peblo Story Buddy ships without bundled font assets. At runtime
# `google_fonts` fetches Nunito, which has incomplete Devanagari and
# Kannada glyph coverage on some Android OEM font stacks (BUG-056).
#
# To ship a kid-safe bundle, drop these TTF/OTF files here and remove
# the `GoogleFonts.nunitoTextTheme` call in `lib/core/theme/app_theme.dart`:
#
#   Nunito-Regular.ttf
#   Nunito-Bold.ttf
#   Nunito-ExtraBold.ttf
#   NotoSansDevanagari-Regular.ttf
#   NotoSansDevanagari-Bold.ttf
#   NotoSansKannada-Regular.ttf
#   NotoSansKannada-Bold.ttf
#
# Then add to pubspec.yaml under flutter:
#
#   fonts:
#     - family: Nunito
#       fonts:
#         - asset: assets/fonts/Nunito-Regular.ttf
#         - asset: assets/fonts/Nunito-Bold.ttf
#           weight: 700
#         - asset: assets/fonts/Nunito-ExtraBold.ttf
#           weight: 900
#     - family: NotoSansDevanagari
#       fonts:
#         - asset: assets/fonts/NotoSansDevanagari-Regular.ttf
#         - asset: assets/fonts/NotoSansDevanagari-Bold.ttf
#           weight: 700
#     - family: NotoSansKannada
#       fonts:
#         - asset: assets/fonts/NotoSansKannada-Regular.ttf
#         - asset: assets/fonts/NotoSansKannada-Bold.ttf
#           weight: 700
