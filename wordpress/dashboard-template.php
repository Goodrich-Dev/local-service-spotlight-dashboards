<?php
/**
 * Template Name: Dashboard Template
 * Description: Displays the embedded Local Service Spotlight dashboard for Client users.
 */

defined('ABSPATH') || exit;

get_header();
?>
<main id="primary" class="site-main spotlight-dashboard-page">
    <section class="dashboard-hero">
        <h1><?php esc_html_e('Client Performance Dashboard', 'local-service-spotlight'); ?></h1>
        <p><?php esc_html_e('Track daily metrics and ETL status across your locations.', 'local-service-spotlight'); ?></p>
    </section>

    <section class="dashboard-embed">
        <?php echo do_shortcode('[spotlight_dashboard]'); ?>
    </section>
</main>
<?php
get_footer();
