{pkgs, ...}: {
  home.packages = [
    # Qt 6.12 no longer pulls in QFile transitively; drop once transmission includes it.
    (pkgs.transmission_4-qt.overrideAttrs (old: {
      postPatch =
        (old.postPatch or "")
        + ''
          sed -i '/#include <QEvent>/a #include <QFile>' qt/DetailsDialog.cc
        '';
    }))
  ];
}
