class_name StoryText
extends RefCounted
## Textos do final. A carta e o título final são EXATOS (conferidos por tools/check_texts.py):
## não mude nenhuma letra ou pontuação sem atualizar o conferidor.

## Carta da Days: 3 parágrafos, mostrados um depois do outro.
const LETTER_1 := "Talvez esse futuro ainda esteja distante. Talvez a vida nos reserve caminhos que ainda nem conhecemos. Mas, se existe uma coisa que eu quero, é continuar descobrindo cada Natal ao seu lado."
const LETTER_2 := "Este foi o nosso primeiro Natal juntas. E eu espero que seja apenas o primeiro de muitos."
## O coração (❤️) do texto original é desenhado na tela, ao lado da assinatura.
const LETTER_3 := "Com amor, Days. ❤️"

## Texto principal da tela final (o "# " do pedido é a marcação de título; aqui ele vira o título grande).
const FINAL_MARKDOWN := "# Feliz Natal, Vanessa."
const FINAL_TITLE := "Feliz Natal, Vanessa."

const CREDITS := [
	"Love Quest: The Christmas Chronicles",
	"",
	"Feito com amor, para a Vanessa.",
	"",
	"Direção, história e coração: Days",
	"Programação e arte (provisória): Claude",
	"Música original, composta por código",
	"",
	"Feito em Godot 4.4",
]
