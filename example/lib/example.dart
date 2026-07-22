import 'package:const_id_builder/annotations.dart';
part './example.cid.g.dart';

class MacCid extends ConstId {
  const MacCid(
    super.syms, {
    super.isRandomized,
    super.namePrefixSeparator,
  }) : super(
    format: '{2}:{2}:{2}:{2}:{2}:{2}',
    alphabet: '0-9A-F',
  );
}

@ConstId([#_uniqDefault])
@ConstId([#publicName, #_privateName], namePrefixSeparator: '-')
@ConstId([#_fixed], isRandomized: false)
@ConstId([#_rand], isRandomized: true)
@ConstId([#_someColor], format: '#{6}', alphabet: '0-9A-F')
@UuidCid([#_someUuid])
@MacCid([#_comeMac])
void main() {
  print('''
    Base:
      ofepkiciv              ==  $_uniqDefault
      publicName-lcfpqfyub   ==  $publicName
      privateName-hkgvfoliy  ==  $_privateName
    Random:
      RandChar(9)            !=  $_rand
      cbaackfwn              ==  $_fixed
    ModifyTmpl:
      #0E52C7                ==  $_someColor
      CC:1E:A3:CF:02:D2      ==  $_comeMac
      cfcb3979-8276-8c20-5961-1d41b6bacd50  ==  $_someUuid
  ''');
}
