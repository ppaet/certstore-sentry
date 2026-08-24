//go:build !windows

package baseline

import "os"

func replaceFile(source, target string) error { return os.Rename(source, target) }
