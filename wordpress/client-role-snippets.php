<?php
/**
 * Plugin Name: Spotlight Client Role Bootstrap
 * Description: Defines the Client role, restricts admin access, and exposes a dashboard shortcode.
 * Version: 1.0.0
 */

if (!defined('ABSPATH')) {
    exit;
}

/**
 * Ensure the Client role exists with the desired capabilities.
 */
function lss_register_client_role() {
    $client_caps = [
        'read'                   => true,
        'edit_posts'             => false,
        'delete_posts'           => false,
        'publish_posts'          => false,
        'edit_pages'             => false,
        'list_users'             => false,
        'manage_options'         => false,
        'edit_theme_options'     => false,
        'edit_dashboard'         => false,
        'view_spotlight_dashboard' => true,
    ];

    if (get_role('client')) {
        $role = get_role('client');
        foreach ($client_caps as $cap => $grant) {
            if ($grant) {
                $role->add_cap($cap);
            } else {
                $role->remove_cap($cap);
            }
        }
    } else {
        add_role('client', __('Client', 'local-service-spotlight'), $client_caps);
    }
}
add_action('init', 'lss_register_client_role');

/**
 * Redirect Client users away from `/wp-admin` except for the dashboard page needed for embeds.
 */
function lss_restrict_client_admin_access() {
    if (!is_user_logged_in() || !current_user_can('client')) {
        return;
    }

    if (!defined('DOING_AJAX') || !DOING_AJAX) {
        $screen = function_exists('get_current_screen') ? get_current_screen() : null;
        $allowed_screens = ['dashboard_page_spotlight-dashboard'];

        if (is_admin() && (!isset($screen->id) || !in_array($screen->id, $allowed_screens, true))) {
            wp_safe_redirect(home_url('/client-dashboard'));
            exit;
        }
    }
}
add_action('current_screen', 'lss_restrict_client_admin_access');

/**
 * Hide the admin bar for Client users on the front-end.
 */
function lss_hide_admin_bar_for_clients() {
    if (current_user_can('client')) {
        show_admin_bar(false);
    }
}
add_action('after_setup_theme', 'lss_hide_admin_bar_for_clients');

/**
 * Register the `[spotlight_dashboard]` shortcode used in the dashboard template.
 */
function lss_register_dashboard_shortcode() {
    add_shortcode('spotlight_dashboard', function () {
        $iframe_src = apply_filters('lss_dashboard_iframe_src', 'https://example.com/embedded-dashboard');
        ob_start();
        ?>
        <div class="spotlight-dashboard">
            <iframe src="<?php echo esc_url($iframe_src); ?>"
                    width="100%"
                    height="720"
                    style="border:0;"
                    allowfullscreen
                    loading="lazy"></iframe>
        </div>
        <?php
        return ob_get_clean();
    });
}
add_action('init', 'lss_register_dashboard_shortcode');
