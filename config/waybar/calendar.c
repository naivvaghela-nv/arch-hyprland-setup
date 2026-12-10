#include <gtk/gtk.h>
#include <gtk-layer-shell.h>
#include <time.h>

static GtkWidget *window;
static GtkWidget *month_label;
static GtkWidget *grid;
static GtkWidget *stage;
static GtkWidget *panel;
static guint animation_tick;
static gint64 animation_start;
static gint64 animation_duration;
static gdouble position;
static gdouble animation_from;
static gdouble animation_target;
static gint current_year;
static gint current_month;

/* Keep the calendar laid out at its final size while one progress value
 * reveals it from the clock. This avoids resizing the layer on every frame. */
typedef struct { GtkEventBox parent_instance; } ClipStage;
typedef struct { GtkEventBoxClass parent_class; } ClipStageClass;
G_DEFINE_TYPE(ClipStage, clip_stage, GTK_TYPE_EVENT_BOX)

static gboolean clip_stage_draw(GtkWidget *widget, cairo_t *cr) {
    GtkAllocation allocation;
    gtk_widget_get_allocation(widget, &allocation);
    gdouble width = allocation.width * (0.18 + 0.82 * position);
    gdouble height = allocation.height * position;
    cairo_save(cr);
    cairo_rectangle(cr, (allocation.width - width) / 2.0, 0, width, height);
    cairo_clip(cr);
    gboolean drawn = GTK_WIDGET_CLASS(clip_stage_parent_class)->draw(widget, cr);
    cairo_restore(cr);
    return drawn;
}

static void clip_stage_class_init(ClipStageClass *klass) {
    GTK_WIDGET_CLASS(klass)->draw = clip_stage_draw;
}

static void clip_stage_init(ClipStage *self) {
    gtk_event_box_set_visible_window(GTK_EVENT_BOX(self), FALSE);
}

static void render_month(void) {
    GDate date;
    g_date_clear(&date, 1);
    g_date_set_dmy(&date, 1, current_month, current_year);
    if (!g_date_valid(&date)) return;

    GDateTime *month = g_date_time_new_local(current_year, current_month, 1, 12, 0, 0);
    gchar *heading = g_date_time_format(month, "%B %Y");
    gtk_label_set_text(GTK_LABEL(month_label), heading);
    g_free(heading);
    g_date_time_unref(month);

    GList *children = gtk_container_get_children(GTK_CONTAINER(grid));
    for (GList *item = children; item; item = item->next)
        gtk_widget_destroy(GTK_WIDGET(item->data));
    g_list_free(children);

    const char *days[] = {"Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"};
    for (int col = 0; col < 7; col++) {
        GtkWidget *label = gtk_label_new(days[col]);
        gtk_style_context_add_class(gtk_widget_get_style_context(label), "weekday");
        gtk_grid_attach(GTK_GRID(grid), label, col, 0, 1, 1);
    }

    GDateTime *now = g_date_time_new_now_local();
    int offset = g_date_get_weekday(&date) - 1;
    int last_day = g_date_get_days_in_month(current_month, current_year);
    for (int cell = 0; cell < 42; cell++) {
        int day = cell - offset + 1;
        char value[4] = "";
        if (day >= 1 && day <= last_day)
            g_snprintf(value, sizeof(value), "%d", day);
        GtkWidget *label = gtk_label_new(value);
        GtkStyleContext *style = gtk_widget_get_style_context(label);
        gtk_style_context_add_class(style, "day");
        if (day >= 1 && day <= last_day &&
            current_year == g_date_time_get_year(now) &&
            current_month == g_date_time_get_month(now) &&
            day == g_date_time_get_day_of_month(now))
            gtk_style_context_add_class(style, "today");
        gtk_grid_attach(GTK_GRID(grid), label, cell % 7, 1 + cell / 7, 1, 1);
    }
    g_date_time_unref(now);
    gtk_widget_show_all(grid);
}

static void shift_month(GtkButton *button, gpointer data) {
    (void)button;
    int shift = GPOINTER_TO_INT(data);
    if ((current_year == 1 && current_month == 1 && shift < 0) ||
        (current_year == 9999 && current_month == 12 && shift > 0)) return;
    current_month += shift;
    if (current_month < 1) { current_month = 12; current_year--; }
    if (current_month > 12) { current_month = 1; current_year++; }
    render_month();
}

static void go_today(GtkButton *button, gpointer data) {
    (void)button; (void)data;
    GDateTime *now = g_date_time_new_now_local();
    current_year = g_date_time_get_year(now);
    current_month = g_date_time_get_month(now);
    g_date_time_unref(now);
    render_month();
}

/* Smoothstep is an S-curve with zero velocity at both ends. */
static gdouble ease_in_out(gdouble progress) {
    return progress * progress * (3.0 - 2.0 * progress);
}

static gboolean animate_calendar(GtkWidget *widget, GdkFrameClock *clock, gpointer data) {
    (void)widget; (void)data;
    gint64 now = gdk_frame_clock_get_frame_time(clock);
    if (animation_start == 0) animation_start = now;
    gdouble progress = (gdouble)(now - animation_start) / animation_duration;
    if (progress > 1.0) progress = 1.0;
    position = animation_from + (animation_target - animation_from) * ease_in_out(progress);
    gtk_widget_set_opacity(panel, position);
    gtk_widget_queue_draw(stage);
    if (progress >= 1.0) {
        animation_tick = 0;
        if (animation_target == 0.0) gtk_widget_destroy(window);
        return G_SOURCE_REMOVE;
    }
    return G_SOURCE_CONTINUE;
}

static void animate_to(gdouble target) {
    if (animation_tick) {
        gtk_widget_remove_tick_callback(stage, animation_tick);
        animation_tick = 0;
    }
    animation_from = position;
    animation_target = target;
    animation_start = 0;
    gdouble distance = target > position ? target - position : position - target;
    if (distance < 0.001) {
        if (target == 0.0) gtk_widget_destroy(window);
        return;
    }
    animation_duration = (gint64)(420000 * distance);
    animation_tick = gtk_widget_add_tick_callback(stage, animate_calendar, NULL, NULL);
}

static void close_calendar(void) {
    if (window) animate_to(0.0);
}

static gboolean reveal_calendar(gpointer data) {
    (void)data;
    if (window && animation_target != 0.0) animate_to(1.0);
    return G_SOURCE_REMOVE;
}

static gboolean key_pressed(GtkWidget *widget, GdkEventKey *event, gpointer data) {
    (void)widget; (void)data;
    if (event->keyval == GDK_KEY_Escape) {
        close_calendar();
        return TRUE;
    }
    if (event->keyval == GDK_KEY_Left || event->keyval == GDK_KEY_Right) {
        shift_month(NULL, GINT_TO_POINTER(event->keyval == GDK_KEY_Left ? -1 : 1));
        return TRUE;
    }
    return FALSE;
}

static void closed(GtkWidget *widget, gpointer data) {
    (void)widget; (void)data;
    if (animation_tick) {
        gtk_widget_remove_tick_callback(stage, animation_tick);
        animation_tick = 0;
    }
    window = NULL;
    stage = NULL;
    panel = NULL;
}

static void activate(GtkApplication *app, gpointer data) {
    (void)data;
    if (window) {
        animate_to(animation_target == 0.0 ? 1.0 : 0.0);
        return;
    }

    window = gtk_application_window_new(app);
    gtk_window_set_title(GTK_WINDOW(window), "Calendar");
    gtk_window_set_resizable(GTK_WINDOW(window), FALSE);
    gtk_layer_init_for_window(GTK_WINDOW(window));
    gtk_layer_set_namespace(GTK_WINDOW(window), "waybar-calendar");
    gtk_layer_set_layer(GTK_WINDOW(window), GTK_LAYER_SHELL_LAYER_TOP);
    gtk_layer_set_anchor(GTK_WINDOW(window), GTK_LAYER_SHELL_EDGE_TOP, TRUE);
    gtk_layer_set_margin(GTK_WINDOW(window), GTK_LAYER_SHELL_EDGE_TOP, 8);
    gtk_layer_set_keyboard_mode(GTK_WINDOW(window), GTK_LAYER_SHELL_KEYBOARD_MODE_ON_DEMAND);
    g_signal_connect(window, "destroy", G_CALLBACK(closed), NULL);
    g_signal_connect(window, "key-press-event", G_CALLBACK(key_pressed), NULL);

    GtkCssProvider *provider = gtk_css_provider_new();
    gchar *css_path = g_build_filename(g_get_user_config_dir(), "waybar", "calendar.css", NULL);
    GError *error = NULL;
    if (!gtk_css_provider_load_from_path(provider, css_path, &error)) {
        g_warning("Could not load calendar style: %s", error->message);
        g_clear_error(&error);
    }
    gtk_style_context_add_provider_for_screen(gdk_screen_get_default(), GTK_STYLE_PROVIDER(provider), GTK_STYLE_PROVIDER_PRIORITY_USER);
    g_object_unref(provider);
    g_free(css_path);

    stage = g_object_new(clip_stage_get_type(), NULL);
    gtk_container_add(GTK_CONTAINER(window), stage);
    panel = gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
    gtk_style_context_add_class(gtk_widget_get_style_context(panel), "calendar-panel");
    gtk_container_add(GTK_CONTAINER(stage), panel);

    GtkWidget *header = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    gtk_style_context_add_class(gtk_widget_get_style_context(header), "calendar-header");
    gtk_box_pack_start(GTK_BOX(panel), header, FALSE, FALSE, 0);
    GtkWidget *previous = gtk_button_new_with_label("‹");
    GtkWidget *next = gtk_button_new_with_label("›");
    gtk_widget_set_tooltip_text(previous, "Previous month");
    gtk_widget_set_tooltip_text(next, "Next month");
    month_label = gtk_label_new("");
    gtk_style_context_add_class(gtk_widget_get_style_context(month_label), "month");
    gtk_widget_set_hexpand(month_label, TRUE);
    gtk_box_pack_start(GTK_BOX(header), previous, FALSE, FALSE, 0);
    gtk_box_pack_start(GTK_BOX(header), month_label, TRUE, TRUE, 0);
    gtk_box_pack_start(GTK_BOX(header), next, FALSE, FALSE, 0);
    g_signal_connect(previous, "clicked", G_CALLBACK(shift_month), GINT_TO_POINTER(-1));
    g_signal_connect(next, "clicked", G_CALLBACK(shift_month), GINT_TO_POINTER(1));

    grid = gtk_grid_new();
    gtk_grid_set_column_homogeneous(GTK_GRID(grid), TRUE);
    gtk_grid_set_row_homogeneous(GTK_GRID(grid), TRUE);
    gtk_box_pack_start(GTK_BOX(panel), grid, TRUE, TRUE, 0);

    GtkWidget *today_button = gtk_button_new_with_label("Today");
    gtk_style_context_add_class(gtk_widget_get_style_context(today_button), "today-button");
    gtk_widget_set_halign(today_button, GTK_ALIGN_CENTER);
    gtk_box_pack_start(GTK_BOX(panel), today_button, FALSE, FALSE, 0);
    g_signal_connect(today_button, "clicked", G_CALLBACK(go_today), NULL);
    go_today(NULL, NULL);
    gtk_widget_show_all(panel);
    GtkRequisition natural_size;
    gtk_widget_get_preferred_size(panel, NULL, &natural_size);
    position = 0.0;
    animation_target = 1.0;
    gtk_widget_set_size_request(window, natural_size.width, natural_size.height);
    gtk_widget_set_opacity(panel, 0.0);
    gtk_widget_show_all(window);
    gtk_window_present(GTK_WINDOW(window));
    g_idle_add(reveal_calendar, NULL);
}

int main(int argc, char **argv) {
    GtkApplication *app = gtk_application_new("local.naiv.waybarcalendar", G_APPLICATION_DEFAULT_FLAGS);
    g_signal_connect(app, "activate", G_CALLBACK(activate), NULL);
    int status = g_application_run(G_APPLICATION(app), argc, argv);
    g_object_unref(app);
    return status;
}
