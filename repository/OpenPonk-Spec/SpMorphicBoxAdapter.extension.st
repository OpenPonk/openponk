Extension { #name : 'SpMorphicBoxAdapter' }

{ #category : '*OpenPonk-Spec' }
SpMorphicBoxAdapter >> setFixedHeight: aNumber toMorph: aMorph [
	"Sets fixed height constraint on aMorph without corrupting its children's TableLayout cell sizes."

	aMorph
		vResizing: #rigid;
		minHeight: aNumber;
		height: aNumber
]

{ #category : '*OpenPonk-Spec' }
SpMorphicBoxAdapter >> setFixedWidth: aNumber toMorph: aMorph [
	"Sets fixed width constraint on aMorph without corrupting its children's TableLayout cell sizes."

	aMorph
		hResizing: #rigid;
		minWidth: aNumber;
		width: aNumber
]
