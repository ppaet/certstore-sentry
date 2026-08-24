// Command docscheck verifies bilingual documentation pairs, local Markdown
// links, and the route inventory in the shared OpenAPI document.
package main

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"sort"
	"strings"

	"gopkg.in/yaml.v3"
)

var markdownLink = regexp.MustCompile(`!?\[[^\]]*\]\(([^) ]+)(?:\s+"[^"]*")?\)`)

func main() {
	var problems []string
	problems = append(problems, checkPairs()...)
	problems = append(problems, checkLinks()...)
	problems = append(problems, checkOpenAPI()...)
	problems = append(problems, checkWorkflow()...)
	if len(problems) != 0 {
		sort.Strings(problems)
		for _, problem := range problems {
			fmt.Fprintln(os.Stderr, "docscheck:", problem)
		}
		os.Exit(1)
	}
	fmt.Println("docscheck: bilingual pairs, local links, OpenAPI routes, and CI YAML are valid")
}

func checkWorkflow() []string {
	data, err := os.ReadFile(filepath.Join(".github", "workflows", "ci.yml"))
	if err != nil {
		return []string{fmt.Sprintf("read CI workflow: %v", err)}
	}
	var workflow struct {
		Jobs map[string]any `yaml:"jobs"`
	}
	if err := yaml.Unmarshal(data, &workflow); err != nil {
		return []string{fmt.Sprintf("parse CI workflow: %v", err)}
	}
	var problems []string
	required := []string{"backend", "backend-targets", "flutter-quality", "flutter-desktop", "flutter-android", "flutter-ios", "real-api-contract"}
	for _, job := range required {
		if _, ok := workflow.Jobs[job]; !ok {
			problems = append(problems, "CI workflow missing job "+job)
		}
	}
	return problems
}

func checkPairs() []string {
	var problems []string
	zh, zhErr := markdownNames(filepath.Join("docs", "zh-CN"))
	en, enErr := markdownNames(filepath.Join("docs", "en"))
	if zhErr != nil {
		problems = append(problems, zhErr.Error())
	}
	if enErr != nil {
		problems = append(problems, enErr.Error())
	}
	for name := range zh {
		if !en[name] {
			problems = append(problems, "missing English pair for docs/zh-CN/"+name)
			continue
		}
		problems = append(problems, requireCounterpart(filepath.Join("docs", "zh-CN", name), "../en/"+name)...)
	}
	for name := range en {
		if !zh[name] {
			problems = append(problems, "missing Chinese pair for docs/en/"+name)
			continue
		}
		problems = append(problems, requireCounterpart(filepath.Join("docs", "en", name), "../zh-CN/"+name)...)
	}
	problems = append(problems, requireCounterpart("README.md", "README.en.md")...)
	problems = append(problems, requireCounterpart("README.en.md", "README.md")...)
	return problems
}

func markdownNames(dir string) (map[string]bool, error) {
	entries, err := os.ReadDir(dir)
	if err != nil {
		return nil, fmt.Errorf("read %s: %w", dir, err)
	}
	names := make(map[string]bool)
	for _, entry := range entries {
		if !entry.IsDir() && strings.EqualFold(filepath.Ext(entry.Name()), ".md") {
			names[entry.Name()] = true
		}
	}
	return names, nil
}

func requireCounterpart(path, target string) []string {
	data, err := os.ReadFile(path)
	if err != nil {
		return []string{fmt.Sprintf("read %s: %v", path, err)}
	}
	if !strings.Contains(filepath.ToSlash(string(data)), target) {
		return []string{fmt.Sprintf("%s does not link to %s", filepath.ToSlash(path), target)}
	}
	return nil
}

func checkLinks() []string {
	paths := []string{"README.md", "README.en.md"}
	err := filepath.WalkDir("docs", func(path string, entry os.DirEntry, err error) error {
		if err != nil {
			return err
		}
		if !entry.IsDir() && strings.EqualFold(filepath.Ext(path), ".md") {
			paths = append(paths, path)
		}
		return nil
	})
	if err != nil {
		return []string{fmt.Sprintf("walk docs: %v", err)}
	}
	var problems []string
	for _, path := range paths {
		data, readErr := os.ReadFile(path)
		if readErr != nil {
			problems = append(problems, fmt.Sprintf("read %s: %v", path, readErr))
			continue
		}
		for _, match := range markdownLink.FindAllStringSubmatch(string(data), -1) {
			target := strings.Trim(match[1], "<>")
			if target == "" || strings.HasPrefix(target, "#") || strings.Contains(target, "://") || strings.HasPrefix(target, "mailto:") {
				continue
			}
			if at := strings.IndexAny(target, "#?"); at >= 0 {
				target = target[:at]
			}
			if target == "" {
				continue
			}
			resolved := filepath.Clean(filepath.Join(filepath.Dir(path), filepath.FromSlash(target)))
			if _, statErr := os.Stat(resolved); statErr != nil {
				problems = append(problems, fmt.Sprintf("%s links to missing %s", filepath.ToSlash(path), target))
			}
		}
	}
	return problems
}

func checkOpenAPI() []string {
	data, err := os.ReadFile(filepath.Join("docs", "openapi.yaml"))
	if err != nil {
		return []string{fmt.Sprintf("read OpenAPI: %v", err)}
	}
	var document struct {
		OpenAPI string                    `yaml:"openapi"`
		Paths   map[string]map[string]any `yaml:"paths"`
	}
	if err := yaml.Unmarshal(data, &document); err != nil {
		return []string{fmt.Sprintf("parse OpenAPI: %v", err)}
	}
	var problems []string
	if !strings.HasPrefix(document.OpenAPI, "3.") {
		problems = append(problems, "docs/openapi.yaml is not OpenAPI 3.x")
	}
	required := []string{
		"/healthz", "/api/v1/version", "/api/v1/dashboard", "/api/v1/scans",
		"/api/v1/scan-jobs/{id}", "/api/v1/certificates", "/api/v1/certificates/{fingerprint}",
		"/api/v1/findings", "/api/v1/diff", "/api/v1/baselines", "/api/v1/baselines/{id}",
	}
	for _, path := range required {
		if _, ok := document.Paths[path]; !ok {
			problems = append(problems, "OpenAPI missing route "+path)
		}
	}
	return problems
}
