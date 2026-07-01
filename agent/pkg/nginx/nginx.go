package nginx

import (
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"text/template"
)

// NginxConfig holds data for generating an Nginx virtual host configuration
type NginxConfig struct {
	Domain        string
	RootDirectory string
	PhpVersion    string
	SocketPath    string
}

// NginxManager coordinates server site blocks
type NginxManager struct {
	AvailableDir string
	EnabledDir   string
}

// NewNginxManager creates a new Nginx configuration director
func NewNginxManager() *NginxManager {
	return &NginxManager{
		AvailableDir: "/etc/nginx/sites-available",
		EnabledDir:   "/etc/nginx/sites-enabled",
	}
}

// nginxTemplate is the virtual host configuration template directing specific PHP version sockets
const nginxTemplate = `server {
    listen 80;
    listen [::]:80;

    server_name {{.Domain}} www.{{.Domain}};
    root {{.RootDirectory}};
    index index.php index.html;

    charset utf-8;

    location / {
        try_files $uri $uri/ /index.php?$query_string;
    }

    location = /favicon.ico { access_log off; log_not_found off; }
    location = /robots.txt  { access_log off; log_not_found off; }

    access_log /var/log/nginx/{{.Domain}}-access.log;
    error_log /var/log/nginx/{{.Domain}}-error.log error;

    location ~ \.php$ {
        include snippets/fastcgi-php.conf;
        fastcgi_pass unix:{{.SocketPath}};
        fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
    }

    location ~ /\.ht {
        deny all;
    }
}
`

var domainRegex = regexp.MustCompile(`^[a-zA-Z0-9.-]+$`)
var versionRegex = regexp.MustCompile(`^[0-9]\.[0-9]$`)

// ConfigureSite writes Nginx site blocks, symlinks them, tests setup, and reloads
func (n *NginxManager) ConfigureSite(domain string, rootDir string, phpVersion string) error {
	if !domainRegex.MatchString(domain) {
		return fmt.Errorf("invalid domain format")
	}
	if !versionRegex.MatchString(phpVersion) {
		return fmt.Errorf("invalid php version: %s", phpVersion)
	}

	socketPath := fmt.Sprintf("/run/php/php%s-fpm-%s.sock", phpVersion, domain)
	availablePath := filepath.Join(n.AvailableDir, fmt.Sprintf("%s.conf", domain))
	enabledPath := filepath.Join(n.EnabledDir, fmt.Sprintf("%s.conf", domain))

	// 1. Create document root directory if missing
	if err := os.MkdirAll(rootDir, 0755); err != nil {
		return fmt.Errorf("failed to create root directory: %w", err)
	}

	// 2. Render Virtual Host config
	tmpl, err := template.New("nginx-vhost").Parse(nginxTemplate)
	if err != nil {
		return fmt.Errorf("failed to parse template: %w", err)
	}

	file, err := os.OpenFile(availablePath, os.O_CREATE|os.O_WRONLY|os.O_TRUNC, 0644)
	if err != nil {
		return fmt.Errorf("failed to write config file: %w", err)
	}
	defer file.Close()

	cfg := NginxConfig{
		Domain:        domain,
		RootDirectory: rootDir,
		PhpVersion:    phpVersion,
		SocketPath:    socketPath,
	}

	if err := tmpl.Execute(file, cfg); err != nil {
		return fmt.Errorf("failed to render config: %w", err)
	}

	// 3. Create symlink to sites-enabled
	if _, err := os.Lstat(enabledPath); err == nil {
		_ = os.Remove(enabledPath) // Remove existing link
	}
	if err := os.Symlink(availablePath, enabledPath); err != nil {
		return fmt.Errorf("failed to create sites-enabled symlink: %w", err)
	}

	// 4. Run test configuration (nginx -t)
	if err := n.TestConfig(); err != nil {
		// Clean up broken symlink to avoid breaking whole nginx service
		_ = os.Remove(enabledPath)
		return fmt.Errorf("nginx config test failed: %w", err)
	}

	// 5. Reload Nginx service
	return n.ReloadNginx()
}

// RemoveSite disables and deletes Nginx configs for the domain
func (n *NginxManager) RemoveSite(domain string) error {
	if !domainRegex.MatchString(domain) {
		return fmt.Errorf("invalid domain format")
	}

	availablePath := filepath.Join(n.AvailableDir, fmt.Sprintf("%s.conf", domain))
	enabledPath := filepath.Join(n.EnabledDir, fmt.Sprintf("%s.conf", domain))

	_ = os.Remove(enabledPath)
	_ = os.Remove(availablePath)

	return n.ReloadNginx()
}

// TestConfig runs nginx -t
func (n *NginxManager) TestConfig() error {
	cmd := exec.Command("nginx", "-t")
	if err := cmd.Run(); err != nil {
		return err
	}
	return nil
}

// ReloadNginx performs systemctl reload nginx
func (n *NginxManager) ReloadNginx() error {
	cmd := exec.Command("systemctl", "reload", "nginx")
	if err := cmd.Run(); err != nil {
		return err
	}
	return nil
}
