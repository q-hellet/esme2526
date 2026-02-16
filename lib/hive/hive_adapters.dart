import 'package:esme2526/models/bet.dart';
import 'package:esme2526/models/data_bet.dart';
import 'package:esme2526/models/user_bet.dart';
import 'package:esme2526/models/nfc_card_mapping.dart';
import 'package:hive_ce/hive.dart';

@GenerateAdapters([
  AdapterSpec<Bet>(),
  AdapterSpec<DataBet>(),
  AdapterSpec<UserBet>(),
  AdapterSpec<NfcCardMapping>(),
])
part 'hive_adapters.g.dart';
