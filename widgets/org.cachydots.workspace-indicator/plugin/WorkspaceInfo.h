// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once

#include <QObject>
#include <QVariant>
#include <QVariantList>
#include <QStringList>

#include <taskmanager/virtualdesktopinfo.h>

class WorkspaceInfo : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList desktopIds READ desktopIds NOTIFY desktopIdsChanged)
    Q_PROPERTY(QStringList desktopNames READ desktopNames NOTIFY desktopNamesChanged)
    Q_PROPERTY(QVariant currentDesktop READ currentDesktop NOTIFY currentDesktopChanged)

public:
    explicit WorkspaceInfo(QObject *parent = nullptr);

    QVariantList desktopIds() const;
    QStringList desktopNames() const;
    QVariant currentDesktop() const;

    Q_INVOKABLE void activate(const QVariant &desktop);
    Q_INVOKABLE void createDesktop(int position);
    Q_INVOKABLE void removeDesktop(int position);

Q_SIGNALS:
    void desktopIdsChanged();
    void desktopNamesChanged();
    void currentDesktopChanged();

private:
    TaskManager::VirtualDesktopInfo m_desktopInfo;
};
