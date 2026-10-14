class FoundryProtocol {
  static const socketChannel = 'module.bonodnd-bridge';

  static const handshakeRequest = 'bonodnd.handshake.request';
  static const handshakeResponse = 'bonodnd.handshake.response';

  static const actorRequest = 'bonodnd.actor.request';
  static const actorResponse = 'bonodnd.actor.response';
  static const actorUpdate = 'bonodnd.actor.update';
  static const actorHpRequest = 'bonodnd.actor.hp.request';
  static const actorHpResponse = 'bonodnd.actor.hp.response';

  static const actorsListRequest = 'bonodnd.actors.list.request';
  static const actorsListResponse = 'bonodnd.actors.list.response';
  static const actorFieldUpdateRequest = 'bonodnd.actor.field.update.request';
  static const actorFieldUpdateResponse = 'bonodnd.actor.field.update.response';

  static const actorRestRequest = 'bonodnd.actor.rest.request';
  static const actorRestResponse = 'bonodnd.actor.rest.response';

  static const error = 'bonodnd.error';
}
