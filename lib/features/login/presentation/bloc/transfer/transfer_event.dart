import 'package:bahasa/core/server/transfer_events.dart';
import 'package:flutter/material.dart';

@immutable
sealed class TransferEvent {}

class InitServer extends TransferEvent {}

class RestartServer extends TransferEvent {}

class CancelTransfer extends TransferEvent {}

class TransferUpdated extends TransferEvent {
  final TransferServerEvent event;
  TransferUpdated(this.event);
}
