package poetree

import (
	"archive/zip"
	"os"
	"path/filepath"
	"testing"

	"github.com/lioilsources/RymoMat/pipeline/internal/norm"
)

const blake = `{"id":"blake---1","year_created":null,"author":{"name":"Blake, William","died":1827},
"source":{"title":"Songs of Experience","year_published":1794},"duplicate":false,"body":[
{"stanza_id":0,"text":"Tyger Tyger, burning bright,","words":[{"form":"bright","lemma":"Bright","xpos":"JJ"},{"form":",","lemma":",","xpos":","}]},
{"stanza_id":0,"text":"In the forests of the night;","words":[{"form":"night","lemma":"night","xpos":"NN"}]},
{"stanza_id":1,"text":"What the hammer?","words":[{"form":"hammer","lemma":"hammer","xpos":"NN"}]}]}`

func TestNormalize(t *testing.T) {
	file := filepath.Join(t.TempDir(), "en.zip")
	f, err := os.Create(file)
	if err != nil {
		t.Fatal(err)
	}
	zw := zip.NewWriter(f)
	for name, body := range map[string]string{
		"en/a.json": blake, "en/b.json": blake,
		"en/c.json":  `{"id":"x","author":null,"source":{},"duplicate":"blake---1","body":[{"stanza_id":0,"text":"Other","words":[]}]}`,
		"en/note.md": "skip",
	} {
		w, err := zw.Create(name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := w.Write([]byte(body)); err != nil {
			t.Fatal(err)
		}
	}
	if err := zw.Close(); err != nil {
		t.Fatal(err)
	}
	f.Close()
	var got []norm.Poem
	st, err := Normalize(file, "en", "", "by-sa", func(p *norm.Poem) error { got = append(got, *p); return nil })
	if err != nil {
		t.Fatal(err)
	}
	if st.Poems != 1 || st.Duplicates != 2 || st.Lines != 3 {
		t.Fatalf("stats = %+v", st)
	}
	if st, err := Normalize(file, "en", "disco", "by-sa", func(*norm.Poem) error { return nil }); err != nil || st.Poems != 0 || st.OtherCorpus != 3 {
		t.Errorf("corpus filter: %+v %v", st, err)
	}
	p := got[0]
	if p.Author != "William Blake" || p.DeathYear != 1827 || p.Year != 1794 || p.Work != "Songs of Experience" {
		t.Errorf("metadata = %+v", p)
	}
	if len(p.Stanzas) != 2 || len(p.Stanzas[0]) != 2 || p.Words[0][0][0].Lemma != "bright" {
		t.Errorf("shape = %+v", p)
	}
}

func TestCredit(t *testing.T) {
	y := func(n int) *int { return &n }
	name, death := authors{{"Wordsworth, William", y(1850)}, {"Coleridge, Samuel Taylor", y(1834)}}.credit()
	if name != "William Wordsworth, Samuel Taylor Coleridge" || death != 1850 {
		t.Errorf("%q %d", name, death)
	}
	if _, death := (authors{{"A", y(1800)}, {"B", nil}}).credit(); death != 0 {
		t.Errorf("unknown death year must block citations, got %d", death)
	}
}

func TestShortTitle(t *testing.T) {
	for in, want := range map[string]string{
		"N.A.":                "",
		"Songs of Experience": "Songs of Experience",
		"Ernst Moritz Arndt: Werke. Teil 1: Gedichte, Herausgegeben von August Lesson, Berlin u.a.: Bong & Co., 1912.":        "Werke. Teil 1: Gedichte",
		"Bechstein, Ludwig: Faustus. Ein Gedicht, Leipzig: Friedrich August Leo, 1833.":                                       "Faustus. Ein Gedicht",
		"Wilhelm Arent (Hg.), Moderne Dichter-Charaktere. Mit Einleitungen von Hermann Conradi, Leipzig: W. Friedrich, 1885.": "Moderne Dichter-Charaktere. Mit Einleitungen von Hermann Conradi",
	} {
		if got := shortTitle(in); got != want {
			t.Errorf("shortTitle(%q) = %q", in, got)
		}
	}
}
