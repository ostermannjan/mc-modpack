// Bounty boards exist only in villages: crafted boards and decrees would let a Create factory
// feed any number of boards at home and print coins without ever visiting a village.
ServerEvents.recipes(event => {
  event.remove({ id: 'bountiful:bountyboard' })
  event.remove({ id: 'bountiful:decree' })
})
