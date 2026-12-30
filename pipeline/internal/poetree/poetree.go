// Package poetree normalizes PoeTree zips (Zenodo 17414036): one JSON file per poem.
package poetree

import (
	"archive/zip"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io"
	"path"
	"regexp"
	"sort"
	"strings"

	"github.com/lioilsources/RymoMat/pipeline/internal/norm"
)

type poem struct {
	ID     string  `json:"id"`
	Year   *int    `json:"year_created"`
	Author authors `json:"author"`
	Source struct {
		Title  string `json:"title"`
		Year   *int   `json:"year_published"`
		Corpus string `json:"corpus"`
	} `json:"source"`
	Body []struct {
		StanzaID int    `json:"stanza_id"`
		Text     string `json:"text"`
		Words    []struct {
			Form  string `json:"form"`
			Lemma string `json:"lemma"`
			XPos  string `json:"xpos"`
		} `json:"words"`
	} `json:"body"`
	Duplicate any `json:"duplicate"`
}

type author struct {
	Name string `json:"name"`
	Died *int   `json:"died"`
}

// authors is one object, null, or a list for joint works.
type authors []author

func (a *authors) UnmarshalJSON(b []byte) error {
	if len(b) > 0 && b[0] == '[' {
		return json.Unmarshal(b, (*[]author)(a))
	}
	if string(b) == "null" {
		return nil
	}
	var one author
	if err := json.Unmarshal(b, &one); err != nil {
		return err
	}
	*a = authors{one}
	return nil
}

// Stats of a normalization run.
type Stats struct {
	Poems, Duplicates, Lines, OtherCorpus int
}

// Normalize streams every poem of the zip in name order. Poems flagged as
// duplicates by PoeTree and exact text copies are skipped.
// corpus, when set, keeps only poems of that source corpus: parts of one zip
// may have different licences.
func Normalize(zipPath, lang, corpus, licenseClass string, fn func(*norm.Poem) error) (Stats, error) {
	var st Stats
	zr, err := zip.OpenReader(zipPath)
	if err != nil {
		return st, err
	}
	defer zr.Close()
	var files []*zip.File
	for _, f := range zr.File {
		if path.Ext(f.Name) == ".json" {
			files = append(files, f)
		}
	}
	sort.Slice(files, func(i, j int) bool { return files[i].Name < files[j].Name })
	seen := map[[32]byte]bool{}
	for _, f := range files {
		var p poem
		if err := readJSON(f, &p); err != nil {
			return st, fmt.Errorf("%s: %w", f.Name, err)
		}
		if corpus != "" && p.Source.Corpus != corpus {
			st.OtherCorpus++
			continue
		}
		n := convert(&p, lang, licenseClass)
		k := sha256.Sum256([]byte(n.Key()))
		if dup(p.Duplicate) || seen[k] {
			st.Duplicates++
			continue
		}
		seen[k] = true
		st.Poems++
		for _, s := range n.Stanzas {
			st.Lines += len(s)
		}
		if err := fn(&n); err != nil {
			return st, err
		}
	}
	return st, nil
}

func readJSON(f *zip.File, v any) error {
	r, err := f.Open()
	if err != nil {
		return err
	}
	defer r.Close()
	b, err := io.ReadAll(r)
	if err != nil {
		return err
	}
	return json.Unmarshal(b, v)
}

// dup accepts both encodings: false, or the id of the original.
func dup(v any) bool {
	switch d := v.(type) {
	case bool:
		return d
	case string:
		return d != ""
	}
	return false
}

func convert(p *poem, lang, licenseClass string) norm.Poem {
	n := norm.Poem{PoemID: p.ID, Work: shortTitle(p.Source.Title), Lang: lang, LicenseClass: licenseClass}
	n.Author, n.DeathYear = p.Author.credit()
	if p.Year != nil {
		n.Year = *p.Year
	} else if p.Source.Year != nil {
		n.Year = *p.Source.Year
	}
	stanza := -1
	for _, l := range p.Body {
		if len(n.Stanzas) == 0 || l.StanzaID != stanza {
			stanza = l.StanzaID
			n.Stanzas = append(n.Stanzas, nil)
			n.Words = append(n.Words, nil)
		}
		toks := make([]norm.Token, 0, len(l.Words))
		for _, w := range l.Words {
			toks = append(toks, norm.Token{Form: w.Form, Lemma: strings.ToLower(w.Lemma), Tag: w.XPos})
		}
		last := len(n.Stanzas) - 1
		n.Stanzas[last] = append(n.Stanzas[last], strings.TrimSpace(l.Text))
		n.Words[last] = append(n.Words[last], toks)
	}
	return n
}

// credit joins the names; the death year is the latest one, or 0 (never
// cited) when it is unknown for anybody.
func (a authors) credit() (string, int) {
	var names []string
	death, known := 0, true
	for _, x := range a {
		names = append(names, displayName(x.Name))
		if x.Died == nil {
			known = false
			continue
		}
		death = max(death, *x.Died)
	}
	if !known {
		death = 0
	}
	return strings.Join(names, ", "), death
}

var titleAuthor = regexp.MustCompile(`^[^:]{3,60}: |^.{3,60}?\(Hg\.\), `)

// shortTitle cuts a full bibliographic record (German part: "Author: Title,
// editor, City: Publisher, year") to the title of the work.
func shortTitle(s string) string {
	s = strings.TrimSpace(s)
	if s == "N.A." {
		return ""
	}
	if len([]rune(s)) <= 60 {
		return s
	}
	t := titleAuthor.ReplaceAllString(s, "")
	t, _, _ = strings.Cut(t, ", ")
	if r := []rune(t); len(r) > 80 {
		t = string(r[:79]) + "…"
	}
	return strings.TrimSpace(t)
}

// displayName turns "Abbey, Henry" into "Henry Abbey".
func displayName(s string) string {
	last, first, ok := strings.Cut(s, ", ")
	if !ok {
		return strings.TrimSpace(s)
	}
	return strings.TrimSpace(first + " " + last)
}
