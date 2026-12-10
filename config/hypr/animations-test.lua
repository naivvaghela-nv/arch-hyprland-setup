hl.config({
    animations = {
        enabled = true,
    },
})

hl.curve("smoothSlide", {
    type = "bezier",
    points = {{0.25, 1}, {0.5, 1}},
})

hl.animation({
    leaf = "windows",
    enabled = true,
    speed = 5,
    bezier = "smoothSlide",
    style = "slide",
})

hl.animation({
    leaf = "windowsIn",
    enabled = true,
    speed = 5,
    bezier = "smoothSlide",
    style = "slide",
})

hl.animation({
    leaf = "windowsOut",
    enabled = true,
    speed = 4,
    bezier = "smoothSlide",
    style = "slide",
})

hl.animation({
    leaf = "border",
    enabled = true,
    speed = 10,
    bezier = "default",
})

hl.animation({
    leaf = "fade",
    enabled = true,
    speed = 6,
    bezier = "smoothSlide",
})

hl.animation({
    leaf = "workspaces",
    enabled = true,
    speed = 5,
    bezier = "smoothSlide",
    style = "slidefade",
})
