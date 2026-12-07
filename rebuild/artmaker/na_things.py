"""The rocks, fallen timber and animal works of North America that Australia's do not cover: ice-carried boulders, scree, lava, canyon stone, conifer logs, driftwood and mounds.

KINDS is read like plants.KINDS (see the top of plants.py): name -> (painter, picture size, how many to paint,
the painter's settings). PAINTERS names any painter of this module's own that the shared ones do not cover:
name -> {"grow": function(rng, spec) giving something with paint(wide, high), "sway": how far its top leans in
a breeze as a share of its height, "lies": True for a thing that lies on the ground and takes its slope}."""

KINDS = {}
PAINTERS = {}
