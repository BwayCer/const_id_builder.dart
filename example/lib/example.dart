import 'package:const_uniq_str_builder/annotations.dart';
part './example.uniqstr.g.dart';

class UniqCssId extends UniqStr {
  const UniqCssId(
    super.lists, {
    super.hashLength,
    super.isRandomized,
    super.isNameAsPrefix,
  }) : super(tmpl: '#{}', separator: '-');
}

class UniqCssName extends UniqStr {
  const UniqCssName(
    super.lists, {
    super.hashLength,
    super.isRandomized,
    super.isNameAsPrefix,
  }) : super(tmpl: '.{}', separator: '-');
}

@UniqStr([#_uniqDefault])
@UniqStr([#publicName, #_privateName], isNameAsPrefix: true)
@UniqStr([#_keyAa], tmpl: 'Key:{}')
const _defaultTxt = _uniqDefault; // ahgjvoex
const _publicTxt = publicName; // publicNameAnDuvxrmwot
const _privateTxt = _privateName; // privateNameAnDavqabkkm
const _keyAaTxt = 'Aa: $_keyAa ($_keyAA)'; // Aa: Key:lruffqzs (lruffqzs)

@UniqStr([#_repeat3Aa], tmpl: 'ID:{}-{}-{}')
@UniqCssId([#_cssIdAa], isNameAsPrefix: true)
@UniqCssName([#_cssNameAa], isNameAsPrefix: true)
const _formatTxt = '$_repeat3AA: $_repeat3Aa';
// vqjkssxi: ID:vqjkssxi-vqjkssxi-vqjkssxi
const _cssIdTxt = '$_cssIdAA: $_cssIdAa';
// cssIdAa-iumvkpkj: #cssIdAa-iumvkpkj
const _cssNameTxt = '$_cssNameAA: $_cssNameAa';
// cssNameAa-tpyvlqsl: .cssNameAa-tpyvlqsl

@UniqStr([#_len3], hashLength: 3)
@UniqStr([#_len9], hashLength: 9)
const _len3Txt = _len3; // dhc
const _len9Txt = _len9; // nstjerrrs

@UniqStr([#_rand], isRandomized: true)
@UniqStr([#_fixed], isRandomized: false)
const _randTxt = _rand; // RandChar(8)
const _fixedTxt = _fixed; // rfdpgdkj

void main() {
  print('''
    Base:
      $_defaultTxt
      $_publicTxt
      $_privateTxt
      $_keyAaTxt
    ModifyTmpl:
      $_formatTxt
      $_cssIdTxt
      $_cssNameTxt
    Length:
      $_len3Txt
      $_len9Txt
    Random:
      $_randTxt
      $_fixedTxt
  ''');
}
