// The Table of Elevation gives creative flight in a column; it would make Aeronautics pointless.
ServerEvents.recipes(event => {
  event.remove({ id: 'bosses_of_mass_destruction:levitation_block' })
})
