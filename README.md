# Îlot

Mini-app de test : un menu dans la Dynamic Island, ouvert par un double tap au dos de l'iPhone.

GitHub compile l'app à chaque envoi. Le fichier `Ilot-ipa` se télécharge dans l'onglet **Actions**, en bas de la dernière compilation réussie. Il contient `Ilot.ipa`, à installer avec Sideloadly.

- **Test A** : l'îlot s'ouvre directement en grand.
- **Test B** : l'îlot s'ouvre en petit, puis une alerte le déplie.
- **Test C** : un panneau affiché par le système.

Le menu se modifie dans `Shared/IlotMenu.swift`. Les fonctions de Utility lancent un raccourci qui doit porter exactement le nom indiqué dans ce fichier.
