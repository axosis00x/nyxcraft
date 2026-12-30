-- Transparent: dim, see-through surfaces.
--
-- No blur on purpose: the shell's layers cover the whole screen, so blurring
-- them slows every frame down, and the edges of a blurred panel don't match the
-- screen frame it hangs from.
return {
    outline = { colors = { "rgba(ffffff66)", "rgba(9ecbff55)" }, angle = 45 },
    outline_variant = "rgba(ffffff22)",
    primary = "rgb(9ecbff)",
    tertiary = "rgb(c9b8ff)",
}
