// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'hive_adapters.dart';

// **************************************************************************
// AdaptersGenerator
// **************************************************************************

class BetAdapter extends TypeAdapter<Bet> {
  @override
  final typeId = 0;

  @override
  Bet read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read()};
    return Bet(
      id: fields[0] as String,
      title: fields[1] as String,
      description: fields[2] as String,
      odds: (fields[3] as num).toDouble(),
      startTime: fields[4] as DateTime,
      endTime: fields[5] as DateTime,
      dataBet: fields[6] as DataBet,
      option1Label: numOfFields > 7 ? fields[7] as String? : null,
      option1Odds: numOfFields > 7 ? (fields[8] as num?)?.toDouble() : null,
      option2Label: numOfFields > 7 ? fields[9] as String? : null,
      option2Odds: numOfFields > 7 ? (fields[10] as num?)?.toDouble() : null,
    );
  }

  @override
  void write(BinaryWriter writer, Bet obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.description)
      ..writeByte(3)
      ..write(obj.odds)
      ..writeByte(4)
      ..write(obj.startTime)
      ..writeByte(5)
      ..write(obj.endTime)
      ..writeByte(6)
      ..write(obj.dataBet)
      ..writeByte(7)
      ..write(obj.option1Label)
      ..writeByte(8)
      ..write(obj.option1Odds)
      ..writeByte(9)
      ..write(obj.option2Label)
      ..writeByte(10)
      ..write(obj.option2Odds);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is BetAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}

class DataBetAdapter extends TypeAdapter<DataBet> {
  @override
  final typeId = 1;

  @override
  DataBet read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read()};
    return DataBet(id: fields[0] as String, videoUrl: fields[1] as String, imgUrl: fields[2] as String, metadata: fields[3] as String?);
  }

  @override
  void write(BinaryWriter writer, DataBet obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.videoUrl)
      ..writeByte(2)
      ..write(obj.imgUrl)
      ..writeByte(3)
      ..write(obj.metadata);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is DataBetAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}

class UserBetAdapter extends TypeAdapter<UserBet> {
  @override
  final typeId = 2;

  @override
  UserBet read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read()};
    return UserBet(
      id: fields[0] as String,
      userId: fields[1] as String,
      betId: fields[2] as String,
      amount: (fields[3] as num).toInt(),
      odds: (fields[4] as num).toDouble(),
      payout: (fields[5] as num).toDouble(),
      createdAt: fields[6] as DateTime,
    );
  }

  @override
  void write(BinaryWriter writer, UserBet obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.userId)
      ..writeByte(2)
      ..write(obj.betId)
      ..writeByte(3)
      ..write(obj.amount)
      ..writeByte(4)
      ..write(obj.odds)
      ..writeByte(5)
      ..write(obj.payout)
      ..writeByte(6)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is UserBetAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}

class NfcCardMappingAdapter extends TypeAdapter<NfcCardMapping> {
  @override
  final typeId = 3;

  @override
  NfcCardMapping read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read()};
    return NfcCardMapping(
      cardUserId: fields[0] as String,
      userAccountId: fields[1] as String,
      createdAt: fields[2] as DateTime,
      lastUsedAt: fields[3] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, NfcCardMapping obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.cardUserId)
      ..writeByte(1)
      ..write(obj.userAccountId)
      ..writeByte(2)
      ..write(obj.createdAt)
      ..writeByte(3)
      ..write(obj.lastUsedAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => identical(this, other) || other is NfcCardMappingAdapter && runtimeType == other.runtimeType && typeId == other.typeId;
}
