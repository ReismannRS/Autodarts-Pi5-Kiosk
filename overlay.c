/* GTK 3 module for Squeekboard. Symbols come from the host application.
 * Only the small public ABI used here is required on Raspberry Pi OS 64 bit. */
#include <stddef.h>
typedef unsigned long GType;
typedef int (*Hook)(void *, unsigned, const void *, void *);
extern GType gtk_widget_get_type(void);
extern void *gtk_widget_get_toplevel(void *);
extern int gtk_widget_get_realized(void *);
extern GType g_type_from_name(const char *);
extern int g_type_check_instance_is_a(void *, GType);
extern void *g_value_get_object(const void *);
extern void g_object_set(void *, const char *, ...);
extern unsigned g_signal_lookup(const char *, GType);
extern unsigned long g_signal_add_emission_hook(unsigned, unsigned, Hook, void *, void (*)(void *));
extern void *g_type_class_ref(GType);

static int on_hierarchy(void *hint, unsigned count, const void *values, void *data) {
    GType surface = g_type_from_name("PhoshLayerSurface");
    if (surface && count) {
        void *window = gtk_widget_get_toplevel(g_value_get_object(values));
        if (window && g_type_check_instance_is_a(window, surface)
                   && !gtk_widget_get_realized(window))
            g_object_set(window, "layer", 3u, NULL);
    }
    return 1;
}

void gtk_module_init(int *argc, char ***argv) {
    g_type_class_ref(gtk_widget_get_type());
    unsigned signal = g_signal_lookup("hierarchy-changed", gtk_widget_get_type());
    if (signal)
        g_signal_add_emission_hook(signal, 0, on_hierarchy, NULL, NULL);
}
