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
const _defaultTxt = _uniqDefault; // ahgjvoex
const _publicTxt = publicName; // publicNameAnDuvxrmwot
const _privateTxt = _privateName; // privateNameAnDavqabkkm

@UniqStr([#_repeat3], tmpl: 'ID:{}-{}-{}')
@UniqCssId([#_cssId], isNameAsPrefix: true)
@UniqCssName([#_cssName], isNameAsPrefix: true)
const _formatTxt = '$_repeat3Orig: $_repeat3';
// ypbqytxf: ID:ypbqytxf-ypbqytxf-ypbqytxf
const _cssIdTxt = '$_cssIdOrig: $_cssId';
// cssId-axmoqkeq: #cssId-axmoqkeq
const _cssNameTxt = '$_cssNameOrig: $_cssName';
// cssName-esasgkxf: .cssName-esasgkxf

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
