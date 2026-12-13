/* Raise Squeekboard above fullscreen windows before its surface is mapped. */
#include <gtk/gtk.h>

static gboolean on_hierarchy(GSignalInvocationHint *hint, guint count,
                             const GValue *values, gpointer data) {
    GType surface = g_type_from_name("PhoshLayerSurface");
    if (surface && count) {
        GtkWidget *window = gtk_widget_get_toplevel(g_value_get_object(values));
        if (window && G_TYPE_CHECK_INSTANCE_TYPE(window, surface)
                   && !gtk_widget_get_realized(window))
            g_object_set(window, "layer", 3u, NULL);
    }
    return TRUE;
}

void gtk_module_init(gint *argc, gchar ***argv) {
    g_type_class_ref(GTK_TYPE_WIDGET);
    guint signal = g_signal_lookup("hierarchy-changed", GTK_TYPE_WIDGET);
    if (signal)
        g_signal_add_emission_hook(signal, 0, on_hierarchy, NULL, NULL);
}
