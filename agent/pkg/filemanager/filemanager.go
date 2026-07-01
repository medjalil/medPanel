package filemanager

import (
	"archive/zip"
	"fmt"
	"io"
	"os"
	"os/user"
	"path/filepath"
	"strconv"
	"strings"
	"syscall"
)

// FileManager handles secure file system tasks for the VPS node
type FileManager struct {
	AllowedBaseDir string // e.g. "/var/www" to restrict standard tenants
}

// NewFileManager creates a file director with a given boundary path
func NewFileManager(baseDir string) *FileManager {
	cleaned := filepath.Clean(baseDir)
	return &FileManager{
		AllowedBaseDir: cleaned,
	}
}

// FileInfo holds metadata about a filesystem entry
type FileInfo struct {
	Name    string
	IsDir   bool
	Size    int64
	Mode    uint32
	ModTime int64
}

// IsSafePath verifies that a clean path resides inside the AllowedBaseDir (to prevent directory traversal)
func (f *FileManager) IsSafePath(targetPath string) (string, error) {
	cleanTarget := filepath.Clean(targetPath)

	// If AllowedBaseDir is set, TargetPath must be a child of AllowedBaseDir
	if f.AllowedBaseDir != "" && f.AllowedBaseDir != "/" {
		if !strings.HasPrefix(cleanTarget, f.AllowedBaseDir) {
			return "", fmt.Errorf("access denied: path escapes secure boundary (%s)", targetPath)
		}
	}
	return cleanTarget, nil
}

// ListDirectory lists files and folders inside a path
func (f *FileManager) ListDirectory(path string) ([]FileInfo, error) {
	safePath, err := f.IsSafePath(path)
	if err != nil {
		return nil, err
	}

	entries, err := os.ReadDir(safePath)
	if err != nil {
		return nil, err
	}

	var results []FileInfo
	for _, entry := range entries {
		info, err := entry.Info()
		if err != nil {
			continue
		}
		
		results = append(results, FileInfo{
			Name:    entry.Name(),
			IsDir:   entry.IsDir(),
			Size:    info.Size(),
			Mode:    uint32(info.Mode()),
			ModTime: info.ModTime().Unix(),
		})
	}
	return results, nil
}

// ReadFile reads a file's complete byte array
func (f *FileManager) ReadFile(path string) ([]byte, error) {
	safePath, err := f.IsSafePath(path)
	if err != nil {
		return nil, err
	}

	info, err := os.Stat(safePath)
	if err != nil {
		return nil, err
	}
	if info.IsDir() {
		return nil, fmt.Errorf("cannot read content of a directory")
	}

	return os.ReadFile(safePath)
}

// WriteFile writes or overwrites content to a path
func (f *FileManager) WriteFile(path string, content []byte) error {
	safePath, err := f.IsSafePath(path)
	if err != nil {
		return err
	}

	// Create parent folders if they don't exist
	dir := filepath.Dir(safePath)
	if err := os.MkdirAll(dir, 0755); err != nil {
		return err
	}

	return os.WriteFile(safePath, content, 0644)
}

// DeletePath deletes a file or recursively deletes a folder
func (f *FileManager) DeletePath(path string) error {
	safePath, err := f.IsSafePath(path)
	if err != nil {
		return err
	}

	// Double check that we do not delete base directory or root path
	if safePath == "/" || safePath == f.AllowedBaseDir {
		return fmt.Errorf("cannot delete base directory or root")
	}

	return os.RemoveAll(safePath)
}

// ChangePermissions updates POSIX permissions (chmod) and ownership (chown)
func (f *FileManager) ChangePermissions(path string, mode uint32, ownerName string, groupName string) error {
	safePath, err := f.IsSafePath(path)
	if err != nil {
		return err
	}

	// Set permissions if mode is non-zero
	if mode != 0 {
		if err := os.Chmod(safePath, os.FileMode(mode)); err != nil {
			return fmt.Errorf("failed to chmod: %w", err)
		}
	}

	// Set ownership if owner or group is specified
	if ownerName != "" || groupName != "" {
		uid, gid := -1, -1

		if ownerName != "" {
			usr, err := user.Lookup(ownerName)
			if err != nil {
				return fmt.Errorf("user lookup failed: %w", err)
			}
			parsedUid, _ := strconv.Atoi(usr.Uid)
			uid = parsedUid
		}

		if groupName != "" {
			grp, err := user.LookupGroup(groupName)
			if err != nil {
				return fmt.Errorf("group lookup failed: %w", err)
			}
			parsedGid, _ := strconv.Atoi(grp.Gid)
			gid = parsedGid
		}

		if err := os.Chown(safePath, uid, gid); err != nil {
			return fmt.Errorf("failed to chown: %w", err)
		}
	}

	return nil
}

// CompressPaths packs multiple target files/folders into a ZIP archive
func (f *FileManager) CompressPaths(targetZip string, sourceDir string, files []string) error {
	safeZip, err := f.IsSafePath(targetZip)
	if err != nil {
		return err
	}
	safeSource, err := f.IsSafePath(sourceDir)
	if err != nil {
		return err
	}

	zipFile, err := os.Create(safeZip)
	if err != nil {
		return err
	}
	defer zipFile.Close()

	archive := zip.NewWriter(zipFile)
	defer archive.Close()

	for _, file := range files {
		fullPath := filepath.Join(safeSource, file)
		safeFullPath, err := f.IsSafePath(fullPath)
		if err != nil {
			continue // Skip dangerous paths
		}

		err = filepath.Walk(safeFullPath, func(path string, info os.FileInfo, err error) error {
			if err != nil {
				return err
			}

			header, err := zip.FileInfoHeader(info)
			if err != nil {
				return err
			}

			// Define relative path in ZIP structure
			relPath, err := filepath.Rel(safeSource, path)
			if err != nil {
				return err
			}
			header.Name = filepath.ToSlash(relPath)

			if info.IsDir() {
				header.Name += "/"
			} else {
				header.Method = zip.Deflate
			}

			writer, err := archive.CreateHeader(header)
			if err != nil {
				return err
			}

			if info.IsDir() {
				return nil
			}

			fileToZip, err := os.Open(path)
			if err != nil {
				return err
			}
			defer fileToZip.Close()

			_, err = io.Copy(writer, fileToZip)
			return err
		})
		if err != nil {
			return err
		}
	}

	return nil
}

// ExtractArchive extracts a ZIP archive into a destination directory
func (f *FileManager) ExtractArchive(targetZip string, destDir string) error {
	safeZip, err := f.IsSafePath(targetZip)
	if err != nil {
		return err
	}
	safeDest, err := f.IsSafePath(destDir)
	if err != nil {
		return err
	}

	reader, err := zip.OpenReader(safeZip)
	if err != nil {
		return err
	}
	defer reader.Close()

	for _, file := range reader.File {
		// Prevent Zip Slip vulnerability by cleaning output paths
		outPath := filepath.Join(safeDest, file.Name)
		if !strings.HasPrefix(filepath.Clean(outPath), safeDest) {
			return fmt.Errorf("illegal file path inside zip archive: %s", file.Name)
		}

		if file.FileInfo().IsDir() {
			if err := os.MkdirAll(outPath, 0755); err != nil {
				return err
			}
			continue
		}

		if err := os.MkdirAll(filepath.Dir(outPath), 0755); err != nil {
			return err
		}

		outFile, err := os.OpenFile(outPath, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, file.Mode())
		if err != nil {
			return err
		}

		rc, err := file.Open()
		if err != nil {
			outFile.Close()
			return err
		}

		_, err = io.Copy(outFile, rc)
		rc.Close()
		outFile.Close()
		if err != nil {
			return err
		}
	}

	return nil
}
