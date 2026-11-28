// Op-only /modpack command: exposes economy functions and world queries to the server
// console so the smoke tests (scripts/smoke-server.ps1) can assert them.

ServerEvents.commandRegistry(event => {
  const { commands: Commands } = event
  const say = (ctx, msg) => { ctx.source.sendSystemMessage(Text.of(msg)); return 1 }

  event.register(Commands.literal('modpack')
    .requires(src => src.hasPermission(4))
    .then(Commands.literal('ping').executes(ctx => say(ctx, 'pong'))))
})
