// Thief: villagers forgive players who bring gifts; coins count as gifts, so reputation
// can be bought back with the pack's currency.
ServerEvents.tags('item', event => {
  event.add('thief:villager_gifts', '#numismatics:coins')
})
