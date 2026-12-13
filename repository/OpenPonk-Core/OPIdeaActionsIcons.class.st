"
Icon provider for standard action icons (such as properties) used within the OpenPonk UI.
"
Class {
	#name : 'OPIdeaActionsIcons',
	#superclass : 'OPIcons',
	#category : 'OpenPonk-Core-Icons',
	#package : 'OpenPonk-Core',
	#tag : 'Icons'
}

{ #category : 'accessing - icons' }
OPIdeaActionsIcons class >> propertiesIcon [

	^ self darkColoredIconAt: #propertiesIcon fromContents: self propertiesIconContents
]

{ #category : 'private - contents' }
OPIdeaActionsIcons class >> propertiesIconContents [
	"Private - Method generated with the content of the file File @ D:\OpenPonk\icons\idea\actions\properties.png"

	^ 'iVBORw0KGgoAAAANSUhEUgAAABAAAAAQCAYAAAAf8/9hAAAAo0lEQVR4XmP4//8/w38KMJiIjIz8HxEZ9R9EA/EZIC4Pi4xOEI9t/Q/EDFVVVVgxigEgxQxIAMSvmLuReAOyp6z+D7XRHEovgRoEUvwfG0YxAKr4GFTzXqAXmskxQAqINwAxP5IYcV4AKYYGIhwTbcCrF08YcAFcmjFcgA3j04zVCxS5AKQY5BUYholBFRMXC7Q0gPxoBBlGMDPhi0aiDKAEAwDjienwe+LcbQAAAABJRU5ErkJggg=='
]
